const std = @import("std");
const config = @import("config.zig");
const inspector = @import("inspector.zig");
const markdown = @import("markdown.zig");

test "config parses toml fields and plugin hooks" {
    const src =
        \\title = "WireDocs"
        \\theme = "terminal"
        \\port = 8080
        \\[[plugins]]
        \\name = "wordcount"
        \\event = "post_build"
        \\command = "echo ok"
    ;
    var cfg = try config.Config.parseToml(std.testing.allocator, src);
    defer cfg.deinit();

    try std.testing.expectEqualStrings("WireDocs", cfg.title);
    try std.testing.expectEqualStrings("terminal", cfg.theme);
    try std.testing.expectEqual(@as(u16, 8080), cfg.port);
    try std.testing.expectEqual(@as(usize, 1), cfg.plugins.items.len);
    try std.testing.expectEqualStrings("wordcount", cfg.plugins.items[0].name);
    try std.testing.expectEqualStrings("post_build", cfg.plugins.items[0].event);
}

test "struct layout computes alignment and padding" {
    const src =
        \\@title SampleHeader
        \\u8 version
        \\u32 length
        \\u16 flags
    ;
    const layout = try inspector.parseStructLayout(std.testing.allocator, src);
    defer std.testing.allocator.free(layout.fields);

    try std.testing.expectEqualStrings("SampleHeader", layout.title);
    try std.testing.expectEqual(@as(usize, 3), layout.fields.len);
    try std.testing.expectEqual(@as(usize, 0), layout.fields[0].offset);
    try std.testing.expectEqual(@as(usize, 4), layout.fields[1].offset);
    try std.testing.expectEqual(@as(usize, 3), layout.fields[1].padding_before);
    try std.testing.expectEqual(@as(usize, 8), layout.fields[2].offset);
    try std.testing.expectEqual(@as(usize, 12), layout.total_size);
    try std.testing.expectEqual(@as(usize, 5), layout.total_padding);
}

test "hex parser parses spaced and compact bytes" {
    const bytes = try inspector.parseHexBytes(std.testing.allocator, "de ad be ef\n010203 // comment");
    defer std.testing.allocator.free(bytes);

    try std.testing.expectEqual(@as(usize, 7), bytes.len);
    try std.testing.expectEqual(@as(u8, 0xde), bytes[0]);
    try std.testing.expectEqual(@as(u8, 0xef), bytes[3]);
    try std.testing.expectEqual(@as(u8, 0x01), bytes[4]);
    try std.testing.expectEqual(@as(u8, 0x03), bytes[6]);
}

test "frontmatter and markdown render struct, hex, and packet widgets" {
    const doc =
        \\---
        \\title: IPv4 Frame
        \\section: Network
        \\order: 2
        \\---
        \\## Overview
        \\Inspect `u32` headers easily.
        \\```packet
        \\@title IPv4
        \\u8 ver_ihl
        \\ipv4 src
        \\@hex
        \\45 c0 a8 01 01
        \\```
    ;
    const res = try markdown.renderMarkdown(std.testing.allocator, doc);
    defer {
        std.testing.allocator.free(res.html);
        std.testing.allocator.free(res.plain_text);
        for (res.toc) |t| {
            std.testing.allocator.free(t.text);
            std.testing.allocator.free(t.id);
        }
        std.testing.allocator.free(res.toc);
    }

    try std.testing.expectEqualStrings("IPv4 Frame", res.meta.title);
    try std.testing.expectEqualStrings("Network", res.meta.section);
    try std.testing.expectEqual(@as(i32, 2), res.meta.order);
    try std.testing.expect(std.mem.indexOf(u8, res.html, "ff-packet") != null);
    try std.testing.expect(std.mem.indexOf(u8, res.html, "192.168.1.1") != null);
    try std.testing.expectEqual(@as(usize, 1), res.toc.len);
    try std.testing.expectEqualStrings("overview", res.toc[0].id);
}

test "slugify normalizes headings" {
    const s = try markdown.slugify(std.testing.allocator, "IPv4 + UDP Header Layout!");
    defer std.testing.allocator.free(s);
    try std.testing.expectEqualStrings("ipv4-udp-header-layout", s);
}
