const std = @import("std");

pub const StructField = struct {
    type_name: []const u8,
    name: []const u8,
    comment: []const u8,
    offset: usize,
    size: usize,
    alignment: usize,
    padding_before: usize,
};

pub const StructLayout = struct {
    title: []const u8,
    fields: []StructField,
    total_size: usize,
    total_padding: usize,
    max_align: usize,
};

pub fn typeSizeAndAlign(type_name: []const u8) struct { size: usize, alignment: usize } {
    if (std.mem.eql(u8, type_name, "u8") or std.mem.eql(u8, type_name, "i8") or std.mem.eql(u8, type_name, "bool")) {
        return .{ .size = 1, .alignment = 1 };
    } else if (std.mem.eql(u8, type_name, "u16") or std.mem.eql(u8, type_name, "i16") or std.mem.eql(u8, type_name, "u16be") or std.mem.eql(u8, type_name, "u16le")) {
        return .{ .size = 2, .alignment = 2 };
    } else if (std.mem.eql(u8, type_name, "u32") or std.mem.eql(u8, type_name, "i32") or std.mem.eql(u8, type_name, "f32") or std.mem.eql(u8, type_name, "u32be") or std.mem.eql(u8, type_name, "u32le") or std.mem.eql(u8, type_name, "ipv4")) {
        return .{ .size = 4, .alignment = 4 };
    } else if (std.mem.eql(u8, type_name, "u64") or std.mem.eql(u8, type_name, "i64") or std.mem.eql(u8, type_name, "f64") or std.mem.eql(u8, type_name, "usize") or std.mem.eql(u8, type_name, "u64be") or std.mem.eql(u8, type_name, "u64le")) {
        return .{ .size = 8, .alignment = 8 };
    } else if (std.mem.eql(u8, type_name, "mac")) {
        return .{ .size = 6, .alignment = 1 };
    } else if (std.mem.startsWith(u8, type_name, "bytes[") or std.mem.startsWith(u8, type_name, "ascii[")) {
        const start = std.mem.indexOfScalar(u8, type_name, '[') orelse return .{ .size = 1, .alignment = 1 };
        const end = std.mem.indexOfScalar(u8, type_name, ']') orelse return .{ .size = 1, .alignment = 1 };
        const n = std.fmt.parseInt(usize, type_name[start + 1 .. end], 10) catch 1;
        return .{ .size = n, .alignment = 1 };
    }
    return .{ .size = 1, .alignment = 1 };
}

pub fn parseStructLayout(allocator: std.mem.Allocator, src: []const u8) !StructLayout {
    var fields: std.ArrayList(StructField) = .empty;
    var title: []const u8 = "Memory Layout";
    var offset: usize = 0;
    var total_padding: usize = 0;
    var max_align: usize = 1;

    var lines = std.mem.splitScalar(u8, src, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \t\r");
        if (line.len == 0) continue;
        if (std.mem.startsWith(u8, line, "@title ")) {
            title = std.mem.trim(u8, line[7..], " \t");
            continue;
        }
        if (line[0] == '#') continue;

        var code_part = line;
        var comment: []const u8 = "";
        if (std.mem.indexOf(u8, line, "//")) |idx| {
            code_part = std.mem.trim(u8, line[0..idx], " \t");
            comment = std.mem.trim(u8, line[idx + 2 ..], " \t");
        } else if (std.mem.indexOfScalar(u8, line, '#')) |idx| {
            code_part = std.mem.trim(u8, line[0..idx], " \t");
            comment = std.mem.trim(u8, line[idx + 1 ..], " \t");
        }
        if (code_part.len == 0) continue;

        var toks = std.mem.tokenizeAny(u8, code_part, " \t;");
        const type_name = toks.next() orelse continue;
        const name = toks.next() orelse "field";

        const info = typeSizeAndAlign(type_name);
        if (info.alignment > max_align) max_align = info.alignment;

        const rem = offset % info.alignment;
        const pad = if (rem == 0) 0 else info.alignment - rem;
        offset += pad;
        total_padding += pad;

        try fields.append(allocator, .{
            .type_name = type_name,
            .name = name,
            .comment = comment,
            .offset = offset,
            .size = info.size,
            .alignment = info.alignment,
            .padding_before = pad,
        });
        offset += info.size;
    }

    const tail_rem = offset % max_align;
    const tail_pad = if (tail_rem == 0) 0 else max_align - tail_rem;
    offset += tail_pad;
    total_padding += tail_pad;

    return .{
        .title = title,
        .fields = try fields.toOwnedSlice(allocator),
        .total_size = offset,
        .total_padding = total_padding,
        .max_align = max_align,
    };
}

pub fn parseHexBytes(allocator: std.mem.Allocator, src: []const u8) ![]u8 {
    var bytes: std.ArrayList(u8) = .empty;
    var lines = std.mem.splitScalar(u8, src, '\n');
    while (lines.next()) |raw| {
        var line = std.mem.trim(u8, raw, " \t\r");
        if (line.len == 0 or line[0] == '#') continue;
        if (std.mem.indexOf(u8, line, "//")) |idx| {
            line = std.mem.trim(u8, line[0..idx], " \t");
        }
        var toks = std.mem.tokenizeAny(u8, line, " \t,:-");
        while (toks.next()) |tok| {
            if (tok.len == 2 and isHex(tok[0]) and isHex(tok[1])) {
                const v = std.fmt.parseInt(u8, tok, 16) catch continue;
                try bytes.append(allocator, v);
            } else if (tok.len >= 4 and tok.len % 2 == 0 and allHex(tok)) {
                var i: usize = 0;
                while (i + 1 < tok.len) : (i += 2) {
                    const v = std.fmt.parseInt(u8, tok[i .. i + 2], 16) catch continue;
                    try bytes.append(allocator, v);
                }
            }
        }
    }
    return try bytes.toOwnedSlice(allocator);
}

fn isHex(c: u8) bool {
    return (c >= '0' and c <= '9') or (c >= 'a' and c <= 'f') or (c >= 'A' and c <= 'F');
}

fn allHex(s: []const u8) bool {
    for (s) |c| {
        if (!isHex(c)) return false;
    }
    return true;
}

pub fn appendFmt(out: *std.ArrayList(u8), allocator: std.mem.Allocator, comptime fmt: []const u8, args: anytype) !void {
    const s = try std.fmt.allocPrint(allocator, fmt, args);
    defer allocator.free(s);
    try out.appendSlice(allocator, s);
}

pub fn renderStructHtml(out: *std.ArrayList(u8), allocator: std.mem.Allocator, src: []const u8) !void {
    const layout = try parseStructLayout(allocator, src);
    defer allocator.free(layout.fields);

    try out.appendSlice(allocator, "<div class=\"ff-widget ff-struct\">\n");
    try out.appendSlice(allocator, "<div class=\"ff-widget-header\">");
    try out.appendSlice(allocator, "<span class=\"ff-badge ff-badge-struct\">STRUCT</span> ");
    try out.appendSlice(allocator, "<strong>");
    try writeEscaped(out, allocator, layout.title);
    try out.appendSlice(allocator, "</strong>");
    try appendFmt(out, allocator, "<span class=\"ff-meta\">{d} bytes · align {d} · {d}B padding</span>", .{
        layout.total_size,
        layout.max_align,
        layout.total_padding,
    });
    try out.appendSlice(allocator, "</div>\n");

    // Visual byte map bar
    try out.appendSlice(allocator, "<div class=\"ff-byte-map\">\n");
    const colors = [_][]const u8{ "#3b82f6", "#8b5cf6", "#10b981", "#f59e0b", "#ec4899", "#06b6d4" };
    for (layout.fields, 0..) |f, i| {
        if (f.padding_before > 0) {
            try appendFmt(out, allocator, "<div class=\"ff-byte-cell ff-pad\" style=\"flex:{d}\" title=\"padding: {d}B\">pad ({d}B)</div>\n", .{
                f.padding_before,
                f.padding_before,
                f.padding_before,
            });
        }
        const color = colors[i % colors.len];
        try appendFmt(out, allocator, "<div class=\"ff-byte-cell\" style=\"flex:{d};border-top:3px solid {s}\" title=\"+{d}..{d} ({d}B) {s}\"><span class=\"ff-cell-name\">", .{
            f.size,
            color,
            f.offset,
            f.offset + f.size - 1,
            f.size,
            f.type_name,
        });
        try writeEscaped(out, allocator, f.name);
        try appendFmt(out, allocator, "</span><span class=\"ff-cell-off\">+{d}</span></div>\n", .{f.offset});
    }
    try out.appendSlice(allocator, "</div>\n");

    // Field table
    try out.appendSlice(allocator, "<div class=\"ff-table-wrap\"><table class=\"ff-table\"><thead><tr><th>Offset</th><th>Type</th><th>Field</th><th>Size</th><th>Notes</th></tr></thead><tbody>\n");
    for (layout.fields) |f| {
        if (f.padding_before > 0) {
            try appendFmt(out, allocator, "<tr class=\"ff-row-pad\"><td>0x{x:0>2}</td><td>pad</td><td><em>(alignment padding)</em></td><td>{d}B</td><td>Inserted for {d}-byte alignment</td></tr>\n", .{
                f.offset - f.padding_before,
                f.padding_before,
                f.alignment,
            });
        }
        try appendFmt(out, allocator, "<tr><td><code>0x{x:0>2}</code></td><td><code>", .{f.offset});
        try writeEscaped(out, allocator, f.type_name);
        try out.appendSlice(allocator, "</code></td><td><strong>");
        try writeEscaped(out, allocator, f.name);
        try appendFmt(out, allocator, "</strong></td><td>{d}B</td><td>", .{f.size});
        try writeEscaped(out, allocator, f.comment);
        try out.appendSlice(allocator, "</td></tr>\n");
    }
    try out.appendSlice(allocator, "</tbody></table></div></div>\n");
}

pub fn renderHexHtml(out: *std.ArrayList(u8), allocator: std.mem.Allocator, src: []const u8) !void {
    const bytes = try parseHexBytes(allocator, src);
    defer allocator.free(bytes);

    try out.appendSlice(allocator, "<div class=\"ff-widget ff-hex\" data-bytes=\"");
    for (bytes, 0..) |b, i| {
        if (i > 0) try out.append(allocator, ',');
        try appendFmt(out, allocator, "{d}", .{b});
    }
    try out.appendSlice(allocator, "\">\n");
    try appendFmt(out, allocator, "<div class=\"ff-widget-header\"><span class=\"ff-badge ff-badge-hex\">HEX</span><strong>Interactive Hex Dump</strong><span class=\"ff-meta\">{d} bytes · click any byte to inspect</span></div>\n", .{bytes.len});

    try out.appendSlice(allocator, "<div class=\"ff-hex-grid\">\n");
    var off: usize = 0;
    while (off < bytes.len) : (off += 16) {
        const end = @min(off + 16, bytes.len);
        try appendFmt(out, allocator, "<div class=\"ff-hex-row\"><span class=\"ff-hex-off\">0x{x:0>4}</span><span class=\"ff-hex-bytes\">", .{off});
        var j: usize = off;
        while (j < off + 16) : (j += 1) {
            if (j < end) {
                try appendFmt(out, allocator, "<button type=\"button\" class=\"ff-byte\" data-off=\"{d}\" data-val=\"{d}\">{x:0>2}</button>", .{ j, bytes[j], bytes[j] });
            } else {
                try out.appendSlice(allocator, "<span class=\"ff-byte-empty\">  </span>");
            }
            if (j == off + 7) try out.appendSlice(allocator, "<span class=\"ff-hex-gap\"></span>");
        }
        try out.appendSlice(allocator, "</span><span class=\"ff-hex-ascii\">");
        j = off;
        while (j < end) : (j += 1) {
            const c = bytes[j];
            if (c >= 32 and c <= 126) {
                try writeEscapedByte(out, allocator, c);
            } else {
                try out.append(allocator, '.');
            }
        }
        try out.appendSlice(allocator, "</span></div>\n");
    }
    try out.appendSlice(allocator, "</div>\n<div class=\"ff-inspector-bar\">Click a byte above to inspect offset, binary, decimal, and multi-byte values.</div></div>\n");
}

pub fn renderPacketHtml(out: *std.ArrayList(u8), allocator: std.mem.Allocator, src: []const u8) !void {
    var title: []const u8 = "Packet Dissection";
    var schema_buf: std.ArrayList(u8) = .empty;
    defer schema_buf.deinit(allocator);
    var hex_buf: std.ArrayList(u8) = .empty;
    defer hex_buf.deinit(allocator);

    var in_hex = false;
    var lines = std.mem.splitScalar(u8, src, '\n');
    while (lines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \t\r");
        if (line.len == 0) continue;
        if (std.mem.startsWith(u8, line, "@title ")) {
            title = std.mem.trim(u8, line[7..], " \t");
            continue;
        }
        if (std.mem.eql(u8, line, "@hex")) {
            in_hex = true;
            continue;
        }
        if (in_hex) {
            try hex_buf.appendSlice(allocator, line);
            try hex_buf.append(allocator, '\n');
        } else {
            try schema_buf.appendSlice(allocator, line);
            try schema_buf.append(allocator, '\n');
        }
    }

    const bytes = try parseHexBytes(allocator, hex_buf.items);
    defer allocator.free(bytes);

    try out.appendSlice(allocator, "<div class=\"ff-widget ff-packet\">\n");
    try out.appendSlice(allocator, "<div class=\"ff-widget-header\"><span class=\"ff-badge ff-badge-packet\">PACKET</span><strong>");
    try writeEscaped(out, allocator, title);
    try appendFmt(out, allocator, "</strong><span class=\"ff-meta\">{d} bytes captured</span></div>\n", .{bytes.len});

    try out.appendSlice(allocator, "<div class=\"ff-table-wrap\"><table class=\"ff-table\"><thead><tr><th>Range</th><th>Field</th><th>Type</th><th>Decoded Value</th><th>Raw Hex</th></tr></thead><tbody>\n");

    var offset: usize = 0;
    var slines = std.mem.splitScalar(u8, schema_buf.items, '\n');
    while (slines.next()) |raw| {
        const line = std.mem.trim(u8, raw, " \t\r");
        if (line.len == 0 or line[0] == '#') continue;
        var toks = std.mem.tokenizeAny(u8, line, " \t");
        const type_name = toks.next() orelse continue;
        const name = toks.next() orelse "field";
        const info = typeSizeAndAlign(type_name);
        if (offset + info.size > bytes.len) break;
        const slice = bytes[offset .. offset + info.size];

        try appendFmt(out, allocator, "<tr><td><code>{d}..{d}</code></td><td><strong>", .{ offset, offset + info.size - 1 });
        try writeEscaped(out, allocator, name);
        try out.appendSlice(allocator, "</strong></td><td><code>");
        try writeEscaped(out, allocator, type_name);
        try out.appendSlice(allocator, "</code></td><td><code>");
        try formatDecodedValue(out, allocator, type_name, slice);
        try out.appendSlice(allocator, "</code></td><td><code>");
        for (slice, 0..) |b, i| {
            if (i > 0) try out.append(allocator, ' ');
            try appendFmt(out, allocator, "{x:0>2}", .{b});
        }
        try out.appendSlice(allocator, "</code></td></tr>\n");
        offset += info.size;
    }

    try out.appendSlice(allocator, "</tbody></table></div></div>\n");
}

fn formatDecodedValue(out: *std.ArrayList(u8), allocator: std.mem.Allocator, type_name: []const u8, slice: []const u8) !void {
    if (std.mem.eql(u8, type_name, "u8") and slice.len == 1) {
        try appendFmt(out, allocator, "{d} (0x{x:0>2})", .{ slice[0], slice[0] });
    } else if ((std.mem.eql(u8, type_name, "u16") or std.mem.eql(u8, type_name, "u16be")) and slice.len == 2) {
        const v = std.mem.readInt(u16, slice[0..2], .big);
        try appendFmt(out, allocator, "{d} (0x{x:0>4})", .{ v, v });
    } else if (std.mem.eql(u8, type_name, "u16le") and slice.len == 2) {
        const v = std.mem.readInt(u16, slice[0..2], .little);
        try appendFmt(out, allocator, "{d} (0x{x:0>4})", .{ v, v });
    } else if ((std.mem.eql(u8, type_name, "u32") or std.mem.eql(u8, type_name, "u32be")) and slice.len == 4) {
        const v = std.mem.readInt(u32, slice[0..4], .big);
        try appendFmt(out, allocator, "{d} (0x{x:0>8})", .{ v, v });
    } else if (std.mem.eql(u8, type_name, "u32le") and slice.len == 4) {
        const v = std.mem.readInt(u32, slice[0..4], .little);
        try appendFmt(out, allocator, "{d} (0x{x:0>8})", .{ v, v });
    } else if (std.mem.eql(u8, type_name, "ipv4") and slice.len == 4) {
        try appendFmt(out, allocator, "{d}.{d}.{d}.{d}", .{ slice[0], slice[1], slice[2], slice[3] });
    } else if (std.mem.eql(u8, type_name, "mac") and slice.len == 6) {
        try appendFmt(out, allocator, "{x:0>2}:{x:0>2}:{x:0>2}:{x:0>2}:{x:0>2}:{x:0>2}", .{ slice[0], slice[1], slice[2], slice[3], slice[4], slice[5] });
    } else if (std.mem.startsWith(u8, type_name, "ascii[")) {
        for (slice) |c| {
            if (c >= 32 and c <= 126) try writeEscapedByte(out, allocator, c) else try out.append(allocator, '.');
        }
    } else {
        for (slice, 0..) |b, i| {
            if (i > 0) try out.append(allocator, ' ');
            try appendFmt(out, allocator, "{x:0>2}", .{b});
        }
    }
}

pub fn writeEscaped(out: *std.ArrayList(u8), allocator: std.mem.Allocator, s: []const u8) !void {
    for (s) |c| {
        try writeEscapedByte(out, allocator, c);
    }
}

pub fn writeEscapedByte(out: *std.ArrayList(u8), allocator: std.mem.Allocator, c: u8) !void {
    switch (c) {
        '<' => try out.appendSlice(allocator, "&lt;"),
        '>' => try out.appendSlice(allocator, "&gt;"),
        '&' => try out.appendSlice(allocator, "&amp;"),
        '"' => try out.appendSlice(allocator, "&quot;"),
        else => try out.append(allocator, c),
    }
}
