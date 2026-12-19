const std = @import("std");
const config = @import("config.zig");
const markdown = @import("markdown.zig");
const plugin = @import("plugin.zig");
const templates = @import("templates.zig");
const inspector = @import("inspector.zig");

pub const PageInfo = struct {
    slug: []u8,
    url: []u8,
    src_path: []u8,
    title: []const u8,
    description: []const u8,
    section: []const u8,
    order: i32,
    html: []u8,
    toc: []markdown.TocEntry,
    plain_text: []u8,
};

pub const BuildSummary = struct {
    pages_built: usize,
    hooks_run: usize,
    elapsed_ms: u64,
};

pub fn buildSite(allocator: std.mem.Allocator, site_dir: []const u8, cfg: *const config.Config) !BuildSummary {
    const start_ns = std.time.nanoTimestamp();
    var hooks_run: usize = 0;

    hooks_run += try plugin.runHooks(allocator, cfg, "pre_build", site_dir, "");

    const docs_path = try std.fs.path.join(allocator, &.{ site_dir, cfg.docs_dir });
    defer allocator.free(docs_path);
    const out_path = try std.fs.path.join(allocator, &.{ site_dir, cfg.out_dir });
    defer allocator.free(out_path);

    std.fs.cwd().makePath(out_path) catch {};

    var pages: std.ArrayList(PageInfo) = .empty;
    defer {
        for (pages.items) |p| {
            allocator.free(p.slug);
            allocator.free(p.url);
            allocator.free(p.src_path);
            allocator.free(p.html);
            allocator.free(p.plain_text);
            for (p.toc) |t| {
                allocator.free(t.text);
                allocator.free(t.id);
            }
            allocator.free(p.toc);
        }
        pages.deinit(allocator);
    }

    var dir = std.fs.cwd().openDir(docs_path, .{ .iterate = true }) catch |err| {
        std.debug.print("Error: could not open docs directory '{s}': {s}\n", .{ docs_path, @errorName(err) });
        return err;
    };
    defer dir.close();

    var arena = std.heap.ArenaAllocator.init(allocator);
    defer arena.deinit();
    const a = arena.allocator();

    var it = dir.iterate();
    while (try it.next()) |entry| {
        if (entry.kind != .file) continue;
        if (!std.mem.endsWith(u8, entry.name, ".md")) continue;

        const content = try dir.readFileAlloc(a, entry.name, 4 * 1024 * 1024);
        const rendered = try markdown.renderMarkdown(allocator, content);
        if (rendered.meta.draft) {
            allocator.free(rendered.html);
            allocator.free(rendered.plain_text);
            for (rendered.toc) |t| {
                allocator.free(t.text);
                allocator.free(t.id);
            }
            allocator.free(rendered.toc);
            continue;
        }

        const stem = entry.name[0 .. entry.name.len - 3];
        const url = if (std.mem.eql(u8, stem, "index"))
            try allocator.dupe(u8, "index.html")
        else
            try std.fmt.allocPrint(allocator, "{s}.html", .{stem});

        try pages.append(allocator, .{
            .slug = try allocator.dupe(u8, stem),
            .url = url,
            .src_path = try std.fs.path.join(allocator, &.{ docs_path, entry.name }),
            .title = rendered.meta.title,
            .description = rendered.meta.description,
            .section = rendered.meta.section,
            .order = rendered.meta.order,
            .html = rendered.html,
            .toc = rendered.toc,
            .plain_text = rendered.plain_text,
        });
    }

    // Sort by order then title
    std.mem.sort(PageInfo, pages.items, {}, struct {
        fn lessThan(_: void, lhs: PageInfo, rhs: PageInfo) bool {
            if (lhs.order != rhs.order) return lhs.order < rhs.order;
            return std.mem.lessThan(u8, lhs.title, rhs.title);
        }
    }.lessThan);

    var out_dir = try std.fs.cwd().openDir(out_path, .{});
    defer out_dir.close();

    // Write static assets
    try out_dir.writeFile(.{ .sub_path = "framefolio.css", .data = templates.css });
    try out_dir.writeFile(.{ .sub_path = "framefolio.js", .data = templates.js });

    // Write HTML pages
    for (pages.items) |p| {
        const html = try wrapPage(allocator, cfg, pages.items, &p);
        defer allocator.free(html);
        try out_dir.writeFile(.{ .sub_path = p.url, .data = html });
        hooks_run += try plugin.runHooks(allocator, cfg, "post_page", site_dir, p.url);
    }

    // Write search index JSON
    var search_buf: std.ArrayList(u8) = .empty;
    defer search_buf.deinit(allocator);
    try search_buf.append(allocator, '[');
    for (pages.items, 0..) |p, idx| {
        if (idx > 0) try search_buf.append(allocator, ',');
        try search_buf.appendSlice(allocator, "{\"title\":\"");
        try writeJsonEscaped(&search_buf, allocator, p.title);
        try search_buf.appendSlice(allocator, "\",\"section\":\"");
        try writeJsonEscaped(&search_buf, allocator, p.section);
        try search_buf.appendSlice(allocator, "\",\"url\":\"");
        try writeJsonEscaped(&search_buf, allocator, p.url);
        try search_buf.appendSlice(allocator, "\",\"body\":\"");
        const max_body = @min(p.plain_text.len, 500);
        try writeJsonEscaped(&search_buf, allocator, p.plain_text[0..max_body]);
        try search_buf.appendSlice(allocator, "\"}");
    }
    try search_buf.append(allocator, ']');
    try out_dir.writeFile(.{ .sub_path = "search-index.json", .data = search_buf.items });

    // Local persistence: .framefolio/history.json
    const state_dir = try std.fs.path.join(allocator, &.{ site_dir, ".framefolio" });
    defer allocator.free(state_dir);
    std.fs.cwd().makePath(state_dir) catch {};
    const end_ns = std.time.nanoTimestamp();
    const elapsed_ms: u64 = @intCast(@max(0, @divTrunc(end_ns - start_ns, 1_000_000)));

    const hist_path = try std.fs.path.join(allocator, &.{ state_dir, "history.json" });
    defer allocator.free(hist_path);
    const hist = try std.fmt.allocPrint(allocator, "{{\"last_build_ms\":{d},\"pages\":{d},\"hooks\":{d},\"theme\":\"{s}\"}}\n", .{
        elapsed_ms,
        pages.items.len,
        hooks_run,
        cfg.theme,
    });
    defer allocator.free(hist);
    try std.fs.cwd().writeFile(.{ .sub_path = hist_path, .data = hist });

    hooks_run += try plugin.runHooks(allocator, cfg, "post_build", site_dir, "");

    return .{
        .pages_built = pages.items.len,
        .hooks_run = hooks_run,
        .elapsed_ms = elapsed_ms,
    };
}

fn wrapPage(allocator: std.mem.Allocator, cfg: *const config.Config, all: []const PageInfo, page: *const PageInfo) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);

    try inspector.appendFmt(&out, allocator, "<!doctype html>\n<html lang=\"en\" data-theme=\"{s}\">\n<head>\n<meta charset=\"utf-8\">\n<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">\n<title>", .{cfg.theme});
    try inspector.writeEscaped(&out, allocator, page.title);
    try out.appendSlice(allocator, " — ");
    try inspector.writeEscaped(&out, allocator, cfg.title);
    try out.appendSlice(allocator, "</title>\n<link rel=\"stylesheet\" href=\"framefolio.css\">\n</head>\n<body>\n");

    // Topbar
    try out.appendSlice(allocator, "<header class=\"ff-topbar\"><div class=\"ff-brand\"><span class=\"ff-brand-dot\"></span><span>");
    try inspector.writeEscaped(&out, allocator, cfg.title);
    try out.appendSlice(allocator, "</span></div><div class=\"ff-top-actions\">");
    try out.appendSlice(allocator, "<span id=\"ff-live-pill\" class=\"ff-live-pill\" style=\"display:none\"><span class=\"ff-live-dot\"></span>Live · Watching</span>");
    try out.appendSlice(allocator, "<input id=\"ff-search-input\" class=\"ff-search\" type=\"search\" placeholder=\"Search docs (/)...\" autocomplete=\"off\">");
    try out.appendSlice(allocator, "<button class=\"ff-btn\" onclick=\"cycleTheme()\" title=\"Switch theme (T)\">Theme</button>");
    try out.appendSlice(allocator, "<button class=\"ff-btn\" onclick=\"toggleHelp()\" title=\"Keyboard shortcuts (?)\">?</button>");
    try out.appendSlice(allocator, "</div></header>\n<div id=\"ff-search-results\" class=\"ff-search-results\"></div>\n");

    // Layout
    try out.appendSlice(allocator, "<div class=\"ff-layout\">\n<aside class=\"ff-sidebar\"><div class=\"ff-nav-group\"><div class=\"ff-nav-label\">Documentation</div>\n");
    for (all) |p| {
        const cls = if (std.mem.eql(u8, p.url, page.url)) "ff-nav-link active" else "ff-nav-link";
        try inspector.appendFmt(&out, allocator, "<a class=\"{s}\" href=\"{s}\">", .{ cls, p.url });
        try inspector.writeEscaped(&out, allocator, p.title);
        try out.appendSlice(allocator, "</a>\n");
    }
    try out.appendSlice(allocator, "</div></aside>\n<main class=\"ff-main\">\n<h1 class=\"ff-doc-title\">");
    try inspector.writeEscaped(&out, allocator, page.title);
    try out.appendSlice(allocator, "</h1>\n");
    if (page.description.len > 0) {
        try out.appendSlice(allocator, "<p class=\"ff-doc-desc\">");
        try inspector.writeEscaped(&out, allocator, page.description);
        try out.appendSlice(allocator, "</p>\n");
    }
    try out.appendSlice(allocator, page.html);
    try out.appendSlice(allocator, "</main>\n<aside class=\"ff-toc\">");
    if (page.toc.len > 0) {
        try out.appendSlice(allocator, "<div class=\"ff-nav-label\">On this page</div>");
        for (page.toc) |t| {
            try inspector.appendFmt(&out, allocator, "<a class=\"ff-toc-link lvl-{d}\" href=\"#{s}\">", .{ t.level, t.id });
            try inspector.writeEscaped(&out, allocator, t.text);
            try out.appendSlice(allocator, "</a>\n");
        }
    }
    try out.appendSlice(allocator, "</aside></div>\n");

    // Help overlay modal
    try out.appendSlice(allocator,
        \\<div id="ff-help-modal" class="ff-modal-backdrop" onclick="if(event.target===this)toggleHelp()">
        \\  <div class="ff-modal">
        \\    <h3>Keyboard Shortcuts</h3>
        \\    <p><span class="ff-kbd">/</span> Focus search bar</p>
        \\    <p><span class="ff-kbd">T</span> Cycle theme (midnight / paper / terminal)</p>
        \\    <p><span class="ff-kbd">?</span> Toggle this shortcuts overlay</p>
        \\    <p><span class="ff-kbd">Esc</span> Close modal or search results</p>
        \\    <button class="ff-btn" onclick="toggleHelp()" style="margin-top:8px">Close</button>
        \\  </div>
        \\</div>
        \\<script src="framefolio.js"></script>
        \\</body></html>
    );

    return try out.toOwnedSlice(allocator);
}

fn writeJsonEscaped(out: *std.ArrayList(u8), allocator: std.mem.Allocator, s: []const u8) !void {
    for (s) |c| {
        switch (c) {
            '"' => try out.appendSlice(allocator, "\\\""),
            '\\' => try out.appendSlice(allocator, "\\\\"),
            '\n', '\r', '\t' => try out.append(allocator, ' '),
            else => {
                if (c >= 32) try out.append(allocator, c);
            },
        }
    }
}
