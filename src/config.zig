const std = @import("std");

pub const PluginHook = struct {
    name: []const u8,
    event: []const u8, // "pre_build", "post_page", "post_build"
    command: []const u8,
};

pub const Config = struct {
    title: []const u8 = "Framefolio Docs",
    description: []const u8 = "Binary, packet, and memory layout documentation",
    base_url: []const u8 = "/",
    theme: []const u8 = "midnight",
    docs_dir: []const u8 = "docs",
    out_dir: []const u8 = "public",
    port: u16 = 4173,
    plugins: std.ArrayList(PluginHook),
    arena: std.heap.ArenaAllocator,

    pub fn init(allocator: std.mem.Allocator) Config {
        return .{
            .plugins = .empty,
            .arena = std.heap.ArenaAllocator.init(allocator),
        };
    }

    pub fn deinit(self: *Config) void {
        self.plugins.deinit(self.arena.allocator());
        self.arena.deinit();
    }

    pub fn parseToml(allocator: std.mem.Allocator, content: []const u8) !Config {
        var cfg = Config.init(allocator);
        errdefer cfg.deinit();
        const a = cfg.arena.allocator();

        var in_plugin = false;
        var cur_name: []const u8 = "";
        var cur_event: []const u8 = "post_build";
        var cur_command: []const u8 = "";

        var lines = std.mem.splitScalar(u8, content, '\n');
        while (lines.next()) |raw_line| {
            const line = std.mem.trim(u8, raw_line, " \t\r");
            if (line.len == 0 or line[0] == '#') continue;

            if (std.mem.eql(u8, line, "[[plugins]]")) {
                if (in_plugin and cur_command.len > 0) {
                    try cfg.plugins.append(a, .{
                        .name = try a.dupe(u8, cur_name),
                        .event = try a.dupe(u8, cur_event),
                        .command = try a.dupe(u8, cur_command),
                    });
                }
                in_plugin = true;
                cur_name = "";
                cur_event = "post_build";
                cur_command = "";
                continue;
            }
            if (line[0] == '[') {
                if (in_plugin and cur_command.len > 0) {
                    try cfg.plugins.append(a, .{
                        .name = try a.dupe(u8, cur_name),
                        .event = try a.dupe(u8, cur_event),
                        .command = try a.dupe(u8, cur_command),
                    });
                }
                in_plugin = false;
                continue;
            }

            const eq_idx = std.mem.indexOfScalar(u8, line, '=') orelse continue;
            const key = std.mem.trim(u8, line[0..eq_idx], " \t");
            const val_raw = std.mem.trim(u8, line[eq_idx + 1 ..], " \t");
            const val = stripQuotes(val_raw);

            if (in_plugin) {
                if (std.mem.eql(u8, key, "name")) {
                    cur_name = val;
                } else if (std.mem.eql(u8, key, "event")) {
                    cur_event = val;
                } else if (std.mem.eql(u8, key, "command")) {
                    cur_command = val;
                }
            } else {
                if (std.mem.eql(u8, key, "title")) {
                    cfg.title = try a.dupe(u8, val);
                } else if (std.mem.eql(u8, key, "description")) {
                    cfg.description = try a.dupe(u8, val);
                } else if (std.mem.eql(u8, key, "base_url")) {
                    cfg.base_url = try a.dupe(u8, val);
                } else if (std.mem.eql(u8, key, "theme")) {
                    cfg.theme = try a.dupe(u8, val);
                } else if (std.mem.eql(u8, key, "docs_dir")) {
                    cfg.docs_dir = try a.dupe(u8, val);
                } else if (std.mem.eql(u8, key, "out_dir")) {
                    cfg.out_dir = try a.dupe(u8, val);
                } else if (std.mem.eql(u8, key, "port")) {
                    cfg.port = std.fmt.parseInt(u16, val, 10) catch cfg.port;
                }
            }
        }

        if (in_plugin and cur_command.len > 0) {
            try cfg.plugins.append(a, .{
                .name = try a.dupe(u8, cur_name),
                .event = try a.dupe(u8, cur_event),
                .command = try a.dupe(u8, cur_command),
            });
        }

        return cfg;
    }
};

fn stripQuotes(s: []const u8) []const u8 {
    if (s.len >= 2 and ((s[0] == '"' and s[s.len - 1] == '"') or (s[0] == '\'' and s[s.len - 1] == '\''))) {
        return s[1 .. s.len - 1];
    }
    return s;
}
