const std = @import("std");
const config = @import("config.zig");
const builder = @import("builder.zig");

pub var global_version: std.atomic.Value(u64) = std.atomic.Value(u64).init(1);

const WatcherCtx = struct {
    allocator: std.mem.Allocator,
    site_dir: []const u8,
    cfg: *const config.Config,
};

fn scanMtimeSum(dir_path: []const u8) i128 {
    var sum: i128 = 0;
    var dir = std.fs.cwd().openDir(dir_path, .{ .iterate = true }) catch return 0;
    defer dir.close();
    var it = dir.iterate();
    while (it.next() catch null) |entry| {
        if (entry.kind != .file) continue;
        const st = dir.statFile(entry.name) catch continue;
        sum +%= st.mtime;
    }
    return sum;
}

fn watchThread(ctx: WatcherCtx) void {
    const docs_path = std.fs.path.join(ctx.allocator, &.{ ctx.site_dir, ctx.cfg.docs_dir }) catch return;
    defer ctx.allocator.free(docs_path);

    var last = scanMtimeSum(docs_path);
    while (true) {
        std.Thread.sleep(600 * std.time.ns_per_ms);
        const cur = scanMtimeSum(docs_path);
        if (cur != last) {
            last = cur;
            if (builder.buildSite(ctx.allocator, ctx.site_dir, ctx.cfg)) |summary| {
                std.debug.print("[reload] rebuilt {d} page(s) in {d}ms\n", .{ summary.pages_built, summary.elapsed_ms });
                _ = global_version.fetchAdd(1, .release);
            } else |err| {
                std.debug.print("[reload] build error: {s}\n", .{@errorName(err)});
            }
        }
    }
}

pub fn serve(allocator: std.mem.Allocator, site_dir: []const u8, cfg: *const config.Config, port: u16) !void {
    const out_path = try std.fs.path.join(allocator, &.{ site_dir, cfg.out_dir });
    defer allocator.free(out_path);

    const addr = try std.net.Address.parseIp("127.0.0.1", port);
    var server = try addr.listen(.{ .reuse_address = true });
    defer server.deinit();

    const watcher = try std.Thread.spawn(.{}, watchThread, .{WatcherCtx{
        .allocator = allocator,
        .site_dir = site_dir,
        .cfg = cfg,
    }});
    watcher.detach();

    std.debug.print("\nframefolio live preview server running!\n", .{});
    std.debug.print("  URL:   http://127.0.0.1:{d}/\n", .{port});
    std.debug.print("  Watch: {s}/{s}\n", .{ site_dir, cfg.docs_dir });
    std.debug.print("  Press Ctrl+C to stop.\n\n", .{});

    while (true) {
        const conn = server.accept() catch |err| {
            std.debug.print("[server] accept error: {s}\n", .{@errorName(err)});
            continue;
        };
        const t = std.Thread.spawn(.{}, handleClient, .{ allocator, conn, out_path }) catch {
            conn.stream.close();
            continue;
        };
        t.detach();
    }
}

fn handleClient(allocator: std.mem.Allocator, conn: std.net.Server.Connection, out_path: []const u8) void {
    defer conn.stream.close();
    var buf: [4096]u8 = undefined;
    const n = conn.stream.read(&buf) catch return;
    if (n == 0) return;

    const req = buf[0..n];
    const line_end = std.mem.indexOf(u8, req, "\r\n") orelse return;
    var parts = std.mem.splitScalar(u8, req[0..line_end], ' ');
    _ = parts.next() orelse return; // method
    const raw_target = parts.next() orelse return;

    const q_idx = std.mem.indexOfScalar(u8, raw_target, '?') orelse raw_target.len;
    const target = raw_target[0..q_idx];

    if (std.mem.eql(u8, target, "/__framefolio/events")) {
        const header = "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nCache-Control: no-cache\r\nConnection: keep-alive\r\n\r\n: connected\n\n";
        conn.stream.writeAll(header) catch return;
        var seen = global_version.load(.acquire);
        while (true) {
            std.Thread.sleep(500 * std.time.ns_per_ms);
            const cur = global_version.load(.acquire);
            if (cur != seen) {
                seen = cur;
                conn.stream.writeAll("event: reload\ndata: now\n\n") catch return;
            }
        }
    }

    var rel = if (target.len > 0 and target[0] == '/') target[1..] else target;
    if (rel.len == 0) rel = "index.html";
    if (std.mem.indexOf(u8, rel, "..") != null) {
        conn.stream.writeAll("HTTP/1.1 403 Forbidden\r\nContent-Length: 9\r\n\r\nForbidden") catch return;
        return;
    }

    const full_path = std.fs.path.join(allocator, &.{ out_path, rel }) catch return;
    defer allocator.free(full_path);

    const data = std.fs.cwd().readFileAlloc(allocator, full_path, 8 * 1024 * 1024) catch {
        conn.stream.writeAll("HTTP/1.1 404 Not Found\r\nContent-Length: 9\r\n\r\nNot Found") catch return;
        return;
    };
    defer allocator.free(data);

    const mime = getMimeType(rel);
    const hdr = std.fmt.allocPrint(allocator, "HTTP/1.1 200 OK\r\nContent-Type: {s}\r\nContent-Length: {d}\r\nConnection: close\r\n\r\n", .{ mime, data.len }) catch return;
    defer allocator.free(hdr);

    conn.stream.writeAll(hdr) catch return;
    conn.stream.writeAll(data) catch return;
}

fn getMimeType(path: []const u8) []const u8 {
    if (std.mem.endsWith(u8, path, ".html")) return "text/html; charset=utf-8";
    if (std.mem.endsWith(u8, path, ".css")) return "text/css; charset=utf-8";
    if (std.mem.endsWith(u8, path, ".js")) return "application/javascript; charset=utf-8";
    if (std.mem.endsWith(u8, path, ".json")) return "application/json; charset=utf-8";
    if (std.mem.endsWith(u8, path, ".svg")) return "image/svg+xml";
    if (std.mem.endsWith(u8, path, ".png")) return "image/png";
    return "application/octet-stream";
}
