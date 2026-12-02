const std = @import("std");
const aoc = @import("aoc.zig");

pub fn main() !void {
    var debug_alloc = std.heap.DebugAllocator(.{}){};
    defer _ = debug_alloc.deinit();
    var arena = std.heap.ArenaAllocator.init(debug_alloc.allocator());
    defer _ = arena.deinit();
    const alloc = arena.allocator();

    const lines2 = try aoc.lines(
        try aoc.readFileToString(
            alloc,
            "input.txt",
        ),
        alloc,
    );

    var values = std.ArrayList(u10).empty;
    for (lines2.items) |line| {
        if (!aoc.containsNonWhitespace(line)) {
            continue;
        }
        const value = try std.fmt.parseInt(u10, line, 10);
        try values.append(alloc, value);
    }

    const sum = try sumMostCommon(&values, alloc);

    std.debug.print("sum = {}\n", .{sum});
}

fn sumMostCommon(input_values: *const std.ArrayList(u10), alloc: std.mem.Allocator) !usize {
    const Counts = std.AutoHashMap(u10, usize);

    var input_counts = Counts.init(alloc);
    for (input_values.items) |val| {
        const entry = try input_counts.getOrPut(val);
        if (!entry.found_existing) {
            entry.value_ptr.* = 0;
        }

        entry.value_ptr.* += 1;
    }

    const Entry = Counts.Entry;

    var inputs_by_count = std.ArrayList(Entry).empty;
    var entries = input_counts.iterator();
    while (entries.next()) |entry| {
        try inputs_by_count.append(alloc, entry);
    }

    std.mem.sort(
        Entry,
        inputs_by_count.items,
        {},
        struct {
            fn compareEntry(_: void, a: Entry, b: Entry) bool {
                return a.value_ptr.* < b.value_ptr.*;
            }
        }.compareEntry,
    );

    const sum: usize = (@as(usize, @intCast(inputs_by_count.items[0].key_ptr.*))) *
        (@as(usize, @intCast(inputs_by_count.items[1].key_ptr.*))) *
        (@as(usize, @intCast(inputs_by_count.items[2].key_ptr.*)));

    std.debug.assert(sum == 449414595);
    return sum;
}
