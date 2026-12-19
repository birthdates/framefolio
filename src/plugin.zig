const std = @import("std");
const config = @import("config.zig");

pub fn runHooks(
    allocator: std.mem.Allocator,
    cfg: *const config.Config,
    event: []const u8,
    site_dir: []const u8,
    page_path: []const u8,
) !usize {
    var executed: usize = 0;
    for (cfg.plugins.items) |hook| {
        if (!std.mem.eql(u8, hook.event, event)) continue;
        executed += 1;

        var env_map = try std.process.getEnvMap(allocator);
        defer env_map.deinit();
        try env_map.put("FRAMEFOLIO_HOOK", event);
        try env_map.put("FRAMEFOLIO_PLUGIN", hook.name);
        try env_map.put("FRAMEFOLIO_SITE_DIR", site_dir);
        try env_map.put("FRAMEFOLIO_OUT_DIR", cfg.out_dir);
        if (page_path.len > 0) {
            try env_map.put("FRAMEFOLIO_PAGE", page_path);
        }

        const argv = [_][]const u8{ "/bin/sh", "-c", hook.command };
        const result = std.process.Child.run(.{
            .allocator = allocator,
            .argv = &argv,
            .cwd = site_dir,
            .env_map = &env_map,
        }) catch |err| {
            std.debug.print("[plugin:{s}] failed to spawn: {s}\n", .{ hook.name, @errorName(err) });
            continue;
        };
        defer allocator.free(result.stdout);
        defer allocator.free(result.stderr);

        const trimmed = std.mem.trim(u8, result.stdout, " \t\r\n");
        if (trimmed.len > 0) {
            std.debug.print("  [plugin:{s}] {s}\n", .{ hook.name, trimmed });
        }
        switch (result.term) {
            .Exited => |code| {
                if (code != 0) {
                    std.debug.print("  [plugin:{s}] exited with code {d}\n", .{ hook.name, code });
                }
            },
            else => {
                std.debug.print("  [plugin:{s}] terminated abnormally\n", .{hook.name});
            },
        }
    }
    return executed;
}
