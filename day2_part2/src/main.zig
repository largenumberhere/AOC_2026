const std = @import("std");
const aoc = @import("aoc.zig");

const Command = u8;
const Tape = std.ArrayList(Command);
const removedCommand: Command = 0;

fn advanceToNextWaypoint(tape: *const Tape, tapePosition: *usize, goal: Command) void {
    // We are not allowed to use the same position twice,
    // even if it matches our goal
    tapePosition.* += 1;

    while (goal != tape.items[tapePosition.*]) {
        tapePosition.* += 1;
    }
}

// Find the command with the largest possible step size from this position.
fn largestStepId(possibleCommands: []const Command, tape: *const Tape, currentTapePos: usize) ?usize {
    var largest_command_distance: ?usize = null;
    var largest_command_id: ?usize = null;
    for (0..possibleCommands.len) |commandId| {
        const command = possibleCommands[commandId];
        if (command == removedCommand) {
            continue;
        }
        var tempPos = currentTapePos;
        advanceToNextWaypoint(tape, &tempPos, command);
        const distance_to = tempPos - currentTapePos;

        if (largest_command_distance == null or distance_to > largest_command_distance.?) {
            largest_command_distance = distance_to;
            largest_command_id = commandId;
        }
    }

    return largest_command_id;
}

fn visitWaypointsGreedy(comands: []Command, tape: *Tape, tape_pos: *usize) !void {
    while (true) {
        const largestNextId = largestStepId(comands, tape, tape_pos.*);
        if (largestNextId == null) {
            break;
        }

        const command = comands[largestNextId.?];
        comands[largestNextId.?] = removedCommand;
        _ = advanceToNextWaypoint(tape, tape_pos, command);
    }
}

pub fn main() !void {
    var debug_alloc = std.heap.DebugAllocator(.{}){};
    defer _ = debug_alloc.deinit();
    var arena = std.heap.ArenaAllocator.init(debug_alloc.allocator());
    defer _ = arena.deinit();
    const alloc = arena.allocator();

    const line = try alloc.dupe(u8, std.mem.trim(
        u8,
        try aoc.readFileToString(
            alloc,
            "input.txt",
        ),
        " \n\r",
    ));

    // No, this is definitely not the most efficient solution, but
    // it is straightforward and seems to work surpsisingly well.
    var tape = Tape.empty;
    for (0..10000) |_| {
        const pattern = "roygbv";
        try tape.appendSlice(alloc, pattern);
    }
    var tape_pos: usize = 0;

    try visitWaypointsGreedy(line, &tape, &tape_pos);

    std.debug.print("Rearanged distance: {}\n", .{tape_pos});
}
