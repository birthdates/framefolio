const std = @import("std");
const config = @import("config.zig");
const builder = @import("builder.zig");
const markdown = @import("markdown.zig");
const server = @import("server.zig");

const VERSION = "0.1.0";

pub fn main() !void {
    const allocator = std.heap.page_allocator;

    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    if (args.len < 2) {
        printHelp();
        return;
    }

    const cmd = args[1];
    if (std.mem.eql(u8, cmd, "--help") or std.mem.eql(u8, cmd, "-h") or std.mem.eql(u8, cmd, "help")) {
        printHelp();
        return;
    }
    if (std.mem.eql(u8, cmd, "--version") or std.mem.eql(u8, cmd, "-v") or std.mem.eql(u8, cmd, "version")) {
        std.debug.print("framefolio {s}\n", .{VERSION});
        return;
    }

    if (std.mem.eql(u8, cmd, "init")) {
        const dir = if (args.len >= 3) args[2] else "my-docs";
        try cmdInit(allocator, dir);
        return;
    }

    if (std.mem.eql(u8, cmd, "build")) {
        const site_dir = if (args.len >= 3) args[2] else ".";
        try cmdBuild(allocator, site_dir);
        return;
    }

    if (std.mem.eql(u8, cmd, "serve")) {
        var site_dir: []const u8 = ".";
        var port_override: ?u16 = null;
        var i: usize = 2;
        while (i < args.len) : (i += 1) {
            if (std.mem.eql(u8, args[i], "--port") and i + 1 < args.len) {
                i += 1;
                port_override = std.fmt.parseInt(u16, args[i], 10) catch null;
            } else {
                site_dir = args[i];
            }
        }
        try cmdServe(allocator, site_dir, port_override);
        return;
    }

    if (std.mem.eql(u8, cmd, "inspect")) {
        if (args.len < 3) {
            std.debug.print("Error: missing file path. Usage: framefolio inspect <file>\n", .{});
            return;
        }
        try cmdInspect(allocator, args[2]);
        return;
    }

    if (std.mem.eql(u8, cmd, "bench")) {
        var iters: usize = 500;
        if (args.len >= 3) {
            iters = std.fmt.parseInt(usize, args[2], 10) catch 500;
        }
        try cmdBench(allocator, iters);
        return;
    }

    std.debug.print("Unknown command: {s}\n\n", .{cmd});
    printHelp();
}

fn loadConfig(allocator: std.mem.Allocator, site_dir: []const u8) !config.Config {
    const cfg_path = try std.fs.path.join(allocator, &.{ site_dir, "framefolio.toml" });
    defer allocator.free(cfg_path);

    const content = std.fs.cwd().readFileAlloc(allocator, cfg_path, 1024 * 1024) catch {
        std.debug.print("Note: no framefolio.toml in '{s}', using defaults.\n", .{site_dir});
        return config.Config.init(allocator);
    };
    defer allocator.free(content);

    return try config.Config.parseToml(allocator, content);
}

fn cmdBuild(allocator: std.mem.Allocator, site_dir: []const u8) !void {
    var cfg = try loadConfig(allocator, site_dir);
    defer cfg.deinit();

    const summary = try builder.buildSite(allocator, site_dir, &cfg);
    std.debug.print("framefolio build complete: {d} page(s), {d} plugin hook(s), {d}ms -> {s}/{s}\n", .{
        summary.pages_built,
        summary.hooks_run,
        summary.elapsed_ms,
        site_dir,
        cfg.out_dir,
    });
}

fn cmdServe(allocator: std.mem.Allocator, site_dir: []const u8, port_override: ?u16) !void {
    var cfg = try loadConfig(allocator, site_dir);
    defer cfg.deinit();

    const summary = try builder.buildSite(allocator, site_dir, &cfg);
    std.debug.print("Initial build: {d} page(s) in {d}ms\n", .{ summary.pages_built, summary.elapsed_ms });
    const port = port_override orelse cfg.port;
    try server.serve(allocator, site_dir, &cfg, port);
}

fn cmdInit(allocator: std.mem.Allocator, dir: []const u8) !void {
    const docs_dir = try std.fs.path.join(allocator, &.{ dir, "docs" });
    defer allocator.free(docs_dir);
    try std.fs.cwd().makePath(docs_dir);

    const toml =
        \\title = "My Binary Docs"
        \\description = "Generated with framefolio"
        \\theme = "midnight"
        \\docs_dir = "docs"
        \\out_dir = "public"
        \\port = 4173
        \\
    ;
    const toml_path = try std.fs.path.join(allocator, &.{ dir, "framefolio.toml" });
    defer allocator.free(toml_path);
    try std.fs.cwd().writeFile(.{ .sub_path = toml_path, .data = toml });

    const sample_md =
        \\---
        \\title: Getting Started
        \\description: Welcome to your new framefolio site.
        \\section: Guide
        \\order: 1
        \\---
        \\
        \\## Packet Header Layout
        \\
        \\```struct
        \\@title FrameHeader
        \\bytes[4] magic    // "FRME"
        \\u8       version  // protocol version
        \\u16      length   // payload length
        \\u32      crc32    // checksum
        \\```
        \\
        \\## Raw Hex Sample
        \\
        \\```hex
        \\46 52 4d 45 01 00 08 de ad be ef
        \\```
        \\
    ;
    const md_path = try std.fs.path.join(allocator, &.{ docs_dir, "index.md" });
    defer allocator.free(md_path);
    try std.fs.cwd().writeFile(.{ .sub_path = md_path, .data = sample_md });

    std.debug.print("Initialized framefolio site in '{s}'\nRun: framefolio serve {s}\n", .{ dir, dir });
}

fn cmdInspect(allocator: std.mem.Allocator, file_path: []const u8) !void {
    const bytes = std.fs.cwd().readFileAlloc(allocator, file_path, 4 * 1024 * 1024) catch |err| {
        std.debug.print("Error: could not read '{s}': {s}\n", .{ file_path, @errorName(err) });
        return;
    };
    defer allocator.free(bytes);

    std.debug.print("Inspecting: {s} ({d} bytes)\n", .{ file_path, bytes.len });
    std.debug.print("--------------------------------------------------------------------\n", .{});
    const limit = @min(bytes.len, 256);
    var off: usize = 0;
    while (off < limit) : (off += 16) {
        const end = @min(off + 16, limit);
        std.debug.print("0x{x:0>4}  ", .{off});
        var j: usize = off;
        while (j < off + 16) : (j += 1) {
            if (j < end) {
                std.debug.print("{x:0>2} ", .{bytes[j]});
            } else {
                std.debug.print("   ", .{});
            }
            if (j == off + 7) std.debug.print(" ", .{});
        }
        std.debug.print(" |", .{});
        j = off;
        while (j < end) : (j += 1) {
            const c = bytes[j];
            const printable: u8 = if (c >= 32 and c <= 126) c else '.';
            std.debug.print("{c}", .{printable});
        }
        std.debug.print("|\n", .{});
    }
    if (bytes.len > limit) {
        std.debug.print("... ({d} more bytes truncated)\n", .{bytes.len - limit});
    }
}

fn cmdBench(allocator: std.mem.Allocator, iters: usize) !void {
    const sample =
        \\---
        \\title: Bench Doc
        \\description: Benchmark payload
        \\---
        \\## Struct Layout
        \\```struct
        \\@title PacketHeader
        \\bytes[4] magic
        \\u8 version
        \\u16 flags
        \\u32 length
        \\u64 timestamp
        \\```
        \\## Hex Dump
        \\```hex
        \\45 00 00 3c 1c 46 40 00 40 06 b1 e6 ac 10 0a 63 ac 10 0a 0c
        \\```
        \\## Packet Dissection
        \\```packet
        \\@title IPv4 Header
        \\u8 ver_ihl
        \\u8 dscp_ecn
        \\u16 total_len
        \\u16 id
        \\u16 flags_frag
        \\u8 ttl
        \\u8 protocol
        \\u16 checksum
        \\ipv4 src_ip
        \\ipv4 dst_ip
        \\@hex
        \\45 00 00 3c 1c 46 40 00 40 06 b1 e6 ac 10 0a 63 ac 10 0a 0c
        \\```
    ;

    const start_ns = std.time.nanoTimestamp();
    var total_bytes: usize = 0;
    for (0..iters) |_| {
        const res = try markdown.renderMarkdown(allocator, sample);
        total_bytes += res.html.len;
        allocator.free(res.html);
        allocator.free(res.plain_text);
        for (res.toc) |t| {
            allocator.free(t.text);
            allocator.free(t.id);
        }
        allocator.free(res.toc);
    }
    const elapsed_ns = std.time.nanoTimestamp() - start_ns;
    const elapsed_ms = @as(f64, @floatFromInt(elapsed_ns)) / 1_000_000.0;
    const pages_per_sec = (@as(f64, @floatFromInt(iters)) / elapsed_ms) * 1000.0;
    const mb_per_sec = ((@as(f64, @floatFromInt(total_bytes)) / (1024.0 * 1024.0)) / elapsed_ms) * 1000.0;

    std.debug.print("framefolio bench ({d} iterations)\n", .{iters});
    std.debug.print("  total time:   {d:.2} ms\n", .{elapsed_ms});
    std.debug.print("  throughput:   {d:.0} pages/sec\n", .{pages_per_sec});
    std.debug.print("  HTML output:  {d:.2} MB/sec\n", .{mb_per_sec});
}

fn printHelp() void {
    std.debug.print(
        \\framefolio {s} — Static docs generator for binary, packet & memory layouts
        \\
        \\Usage:
        \\  framefolio init [dir]          Scaffold a new docs site
        \\  framefolio build [dir]         Build static HTML site + search index
        \\  framefolio serve [dir]         Build and serve with SSE live hot-reload
        \\  framefolio inspect <file>      Hex+ASCII inspect a binary file in terminal
        \\  framefolio bench [iterations]  Run Markdown + inspector benchmark
        \\  framefolio --version           Print version
        \\  framefolio --help              Show this help
        \\
    , .{VERSION});
}
