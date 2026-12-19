const std = @import("std");
const inspector = @import("inspector.zig");

pub const TocEntry = struct {
    level: u8,
    text: []const u8,
    id: []const u8,
};

pub const Frontmatter = struct {
    title: []const u8 = "Untitled",
    description: []const u8 = "",
    section: []const u8 = "Guide",
    order: i32 = 100,
    draft: bool = false,
};

pub const RenderedDoc = struct {
    meta: Frontmatter,
    html: []u8,
    toc: []TocEntry,
    plain_text: []u8,
};

pub fn parseFrontmatter(content: []const u8) struct { meta: Frontmatter, body: []const u8 } {
    var meta = Frontmatter{};
    if (!std.mem.startsWith(u8, content, "---\n") and !std.mem.startsWith(u8, content, "---\r\n")) {
        return .{ .meta = meta, .body = content };
    }
    const start = if (std.mem.startsWith(u8, content, "---\r\n")) @as(usize, 5) else @as(usize, 4);
    const end_idx = std.mem.indexOf(u8, content[start..], "\n---") orelse return .{ .meta = meta, .body = content };
    const header = content[start .. start + end_idx];
    var body_start = start + end_idx + 4;
    if (body_start < content.len and content[body_start] == '\r') body_start += 1;
    if (body_start < content.len and content[body_start] == '\n') body_start += 1;

    var lines = std.mem.splitScalar(u8, header, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \t\r");
        const colon = std.mem.indexOfScalar(u8, line, ':') orelse continue;
        const key = std.mem.trim(u8, line[0..colon], " \t");
        var val = std.mem.trim(u8, line[colon + 1 ..], " \t");
        if (val.len >= 2 and ((val[0] == '"' and val[val.len - 1] == '"') or (val[0] == '\'' and val[val.len - 1] == '\''))) {
            val = val[1 .. val.len - 1];
        }
        if (std.mem.eql(u8, key, "title")) {
            meta.title = val;
        } else if (std.mem.eql(u8, key, "description")) {
            meta.description = val;
        } else if (std.mem.eql(u8, key, "section")) {
            meta.section = val;
        } else if (std.mem.eql(u8, key, "order")) {
            meta.order = std.fmt.parseInt(i32, val, 10) catch 100;
        } else if (std.mem.eql(u8, key, "draft")) {
            meta.draft = std.mem.eql(u8, val, "true");
        }
    }

    return .{ .meta = meta, .body = content[body_start..] };
}

pub fn renderMarkdown(allocator: std.mem.Allocator, content: []const u8) !RenderedDoc {
    const fm = parseFrontmatter(content);
    var out: std.ArrayList(u8) = .empty;
    errdefer out.deinit(allocator);
    var plain: std.ArrayList(u8) = .empty;
    errdefer plain.deinit(allocator);
    var toc: std.ArrayList(TocEntry) = .empty;
    errdefer toc.deinit(allocator);

    var in_fence = false;
    var fence_lang: []const u8 = "";
    var fence_buf: std.ArrayList(u8) = .empty;
    defer fence_buf.deinit(allocator);

    var in_ul = false;
    var in_ol = false;

    var lines = std.mem.splitScalar(u8, fm.body, '\n');
    while (lines.next()) |raw_line| {
        const line = std.mem.trimEnd(u8, raw_line, "\r");

        if (std.mem.startsWith(u8, line, "```")) {
            if (!in_fence) {
                if (in_ul) {
                    try out.appendSlice(allocator, "</ul>\n");
                    in_ul = false;
                }
                if (in_ol) {
                    try out.appendSlice(allocator, "</ol>\n");
                    in_ol = false;
                }
                in_fence = true;
                fence_lang = std.mem.trim(u8, line[3..], " \t");
                fence_buf.clearRetainingCapacity();
            } else {
                in_fence = false;
                if (std.mem.eql(u8, fence_lang, "struct")) {
                    try inspector.renderStructHtml(&out, allocator, fence_buf.items);
                } else if (std.mem.eql(u8, fence_lang, "hex")) {
                    try inspector.renderHexHtml(&out, allocator, fence_buf.items);
                } else if (std.mem.eql(u8, fence_lang, "packet")) {
                    try inspector.renderPacketHtml(&out, allocator, fence_buf.items);
                } else {
                    try out.appendSlice(allocator, "<pre class=\"ff-code\"><code class=\"language-");
                    try inspector.writeEscaped(&out, allocator, fence_lang);
                    try out.appendSlice(allocator, "\">");
                    try inspector.writeEscaped(&out, allocator, fence_buf.items);
                    try out.appendSlice(allocator, "</code></pre>\n");
                }
                fence_lang = "";
            }
            continue;
        }

        if (in_fence) {
            try fence_buf.appendSlice(allocator, line);
            try fence_buf.append(allocator, '\n');
            continue;
        }

        const trimmed = std.mem.trim(u8, line, " \t");
        if (trimmed.len == 0) {
            if (in_ul) {
                try out.appendSlice(allocator, "</ul>\n");
                in_ul = false;
            }
            if (in_ol) {
                try out.appendSlice(allocator, "</ol>\n");
                in_ol = false;
            }
            continue;
        }

        // Headings
        if (trimmed[0] == '#') {
            var level: usize = 0;
            while (level < trimmed.len and trimmed[level] == '#' and level < 6) : (level += 1) {}
            if (level < trimmed.len and trimmed[level] == ' ') {
                if (in_ul) {
                    try out.appendSlice(allocator, "</ul>\n");
                    in_ul = false;
                }
                if (in_ol) {
                    try out.appendSlice(allocator, "</ol>\n");
                    in_ol = false;
                }
                const text = std.mem.trim(u8, trimmed[level + 1 ..], " \t");
                const slug = try slugify(allocator, text);
                if (level >= 2 and level <= 3) {
                    try toc.append(allocator, .{
                        .level = @intCast(level),
                        .text = try allocator.dupe(u8, text),
                        .id = slug,
                    });
                }
                try inspector.appendFmt(&out, allocator, "<h{d} id=\"{s}\"><a class=\"ff-anchor\" href=\"#{s}\">#</a>", .{ level, slug, slug });
                try renderInline(&out, allocator, text);
                try inspector.appendFmt(&out, allocator, "</h{d}>\n", .{level});
                try plain.appendSlice(allocator, text);
                try plain.append(allocator, ' ');
                continue;
            }
        }

        // Horizontal rule
        if (std.mem.eql(u8, trimmed, "---") or std.mem.eql(u8, trimmed, "***")) {
            try out.appendSlice(allocator, "<hr/>\n");
            continue;
        }

        // Blockquote
        if (std.mem.startsWith(u8, trimmed, "> ")) {
            try out.appendSlice(allocator, "<blockquote><p>");
            try renderInline(&out, allocator, trimmed[2..]);
            try out.appendSlice(allocator, "</p></blockquote>\n");
            try plain.appendSlice(allocator, trimmed[2..]);
            try plain.append(allocator, ' ');
            continue;
        }

        // Unordered list
        if (std.mem.startsWith(u8, trimmed, "- ") or std.mem.startsWith(u8, trimmed, "* ")) {
            if (!in_ul) {
                try out.appendSlice(allocator, "<ul>\n");
                in_ul = true;
            }
            try out.appendSlice(allocator, "<li>");
            try renderInline(&out, allocator, trimmed[2..]);
            try out.appendSlice(allocator, "</li>\n");
            try plain.appendSlice(allocator, trimmed[2..]);
            try plain.append(allocator, ' ');
            continue;
        }

        // Paragraph
        if (in_ul) {
            try out.appendSlice(allocator, "</ul>\n");
            in_ul = false;
        }
        try out.appendSlice(allocator, "<p>");
        try renderInline(&out, allocator, trimmed);
        try out.appendSlice(allocator, "</p>\n");
        try plain.appendSlice(allocator, trimmed);
        try plain.append(allocator, ' ');
    }

    if (in_ul) try out.appendSlice(allocator, "</ul>\n");
    if (in_ol) try out.appendSlice(allocator, "</ol>\n");

    return .{
        .meta = fm.meta,
        .html = try out.toOwnedSlice(allocator),
        .toc = try toc.toOwnedSlice(allocator),
        .plain_text = try plain.toOwnedSlice(allocator),
    };
}

fn renderInline(out: *std.ArrayList(u8), allocator: std.mem.Allocator, text: []const u8) !void {
    var i: usize = 0;
    while (i < text.len) {
        if (text[i] == '`') {
            if (std.mem.indexOfScalarPos(u8, text, i + 1, '`')) |end| {
                try out.appendSlice(allocator, "<code>");
                try inspector.writeEscaped(out, allocator, text[i + 1 .. end]);
                try out.appendSlice(allocator, "</code>");
                i = end + 1;
                continue;
            }
        }
        if (i + 1 < text.len and text[i] == '*' and text[i + 1] == '*') {
            if (std.mem.indexOfPos(u8, text, i + 2, "**")) |end| {
                try out.appendSlice(allocator, "<strong>");
                try inspector.writeEscaped(out, allocator, text[i + 2 .. end]);
                try out.appendSlice(allocator, "</strong>");
                i = end + 2;
                continue;
            }
        }
        if (text[i] == '[') {
            if (std.mem.indexOfScalarPos(u8, text, i + 1, ']')) |mid| {
                if (mid + 1 < text.len and text[mid + 1] == '(') {
                    if (std.mem.indexOfScalarPos(u8, text, mid + 2, ')')) |end| {
                        try out.appendSlice(allocator, "<a href=\"");
                        try inspector.writeEscaped(out, allocator, text[mid + 2 .. end]);
                        try out.appendSlice(allocator, "\">");
                        try inspector.writeEscaped(out, allocator, text[i + 1 .. mid]);
                        try out.appendSlice(allocator, "</a>");
                        i = end + 1;
                        continue;
                    }
                }
            }
        }
        try inspector.writeEscapedByte(out, allocator, text[i]);
        i += 1;
    }
}

pub fn slugify(allocator: std.mem.Allocator, text: []const u8) ![]u8 {
    var out: std.ArrayList(u8) = .empty;
    var prev_dash = false;
    for (text) |c| {
        if ((c >= 'a' and c <= 'z') or (c >= '0' and c <= '9')) {
            try out.append(allocator, c);
            prev_dash = false;
        } else if (c >= 'A' and c <= 'Z') {
            try out.append(allocator, c + 32);
            prev_dash = false;
        } else if (!prev_dash and out.items.len > 0) {
            try out.append(allocator, '-');
            prev_dash = true;
        }
    }
    if (out.items.len > 0 and out.items[out.items.len - 1] == '-') {
        _ = out.pop();
    }
    return try out.toOwnedSlice(allocator);
}
