const std = @import("std");
const aoc = @import("aoc.zig");

pub fn main() !void {
    // debug allocator
    const debug = false;

    var debug_alloc = std.heap.DebugAllocator(.{}){};
    defer _ = debug_alloc.deinit();

    var arena = std.heap.ArenaAllocator.init(debug_alloc.allocator());
    defer _ = arena.deinit();

    const alloc = if (debug) debug_alloc.allocator() else arena.allocator();
    // _ = alloc;

    const matches = try aoc.regexMatches("[a-z]{1,4}", "meowaa", alloc);
    for (matches.items) |match| {
        std.debug.print("{s}\n", .{match});
    }
}
