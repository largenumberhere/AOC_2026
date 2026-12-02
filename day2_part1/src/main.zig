const std = @import("std");
const aoc = @import("aoc.zig");

fn distanceToNextWaypoint(tape: *const std.ArrayList(u8), position: *usize, goal: u8) usize {
    var new_pos = position.*;

    // we have to always advance
    new_pos += 1;

    while (goal != tape.items[new_pos]) {
        new_pos += 1;
    }

    const advancedBy = new_pos - position.*;
    position.* = new_pos;
    return advancedBy;
}

pub fn main() !void {
    var debug_alloc = std.heap.DebugAllocator(.{}){};
    defer _ = debug_alloc.deinit();
    var arena = std.heap.ArenaAllocator.init(debug_alloc.allocator());
    defer _ = arena.deinit();
    const alloc = arena.allocator();

    const line = std.mem.trim(
        u8,
        try aoc.readFileToString(
            alloc,
            "input.txt",
        ),
        " \n\r",
    );

    var tape = std.ArrayList(u8).empty;
    for (0..1000) |_| {
        const pattern = "roygbv";
        try tape.appendSlice(alloc, pattern);
    }

    var tape_position: usize = 0;
    for (line) |input| {
        const step = distanceToNextWaypoint(&tape, &tape_position, input);
        _ = step;
    }

    std.debug.print("{}\n", .{tape_position});
}
