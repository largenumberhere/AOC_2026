const std = @import("std");
const aoc = @import("aoc.zig");

const ArrayList = std.ArrayList;
const Id = i16;
const LightConnection = struct {
    connections: [4]?Id = [4]?Id{ null, null, null, null },
    connectionsCount: u16 = 0,
};

const LightConnections = std.AutoHashMap(Id, LightConnection);

const LightInstruction = struct {
    from: Id,
    tos: std.ArrayList(Id),
};

const Instructions = ArrayList(LightInstruction);
fn deinitInstructions(instructions: *Instructions, alloc: Allocator) void {
    for (instructions.items) |*instruction| {
        instruction.tos.deinit(alloc);
    }

    instructions.deinit(alloc);
}

const Allocator = std.mem.Allocator;
fn parseInstructions(filePath: []const u8, alloc: Allocator) !Instructions {
    const fileContents = try aoc.readFileToString(
        alloc,
        filePath,
    );
    defer alloc.free(fileContents);

    var lines = try aoc.lines(std.mem.trim(
        u8,
        fileContents,
        " \r",
    ), alloc);
    defer {
        for (lines.items) |line| {
            alloc.free(line);
        }
        lines.deinit(alloc);
    }

    var light_instructions = Instructions.empty;
    for (lines.items) |line| {
        if (!aoc.containsNonWhitespace(line)) {
            continue;
        }

        var dash_separated = std.mem.splitScalar(u8, line, '-');
        const from_str = dash_separated.next().?;
        const from = try std.fmt.parseInt(Id, from_str, 10);

        const right = dash_separated.next().?;
        var comma_separated = std.mem.splitScalar(u8, right, ',');
        var tos = std.ArrayList(Id).empty;
        while (comma_separated.next()) |to_str| {
            const to = try std.fmt.parseInt(Id, to_str, 10);
            try tos.append(alloc, to);
        }

        const light_instruction = LightInstruction{
            .from = from,
            .tos = tos,
        };
        try light_instructions.append(alloc, light_instruction);
    }

    return light_instructions;
}

fn debugInstructions(light_instructions: Instructions) void {
    for (light_instructions.items) |*instruction| {
        std.debug.print("from: {}. to: ", .{instruction.from});
        for (instruction.tos.items) |to| {
            std.debug.print("{}, ", .{to});
        }
        std.debug.print("\n", .{});
    }
}

fn initConnections(instructions: Instructions, alloc: Allocator) !LightConnections {
    var connections = LightConnections.init(alloc);
    for (instructions.items) |instruction| {

        // forward connections
        const entry1 = try connections.getOrPutValue(instruction.from, LightConnection{});
        for (instruction.tos.items) |to| {
            const connection1 = entry1.value_ptr;
            connection1.connections[connection1.connectionsCount] = to;
            connection1.connectionsCount += 1;
        }

        // backwards connections
        for (instruction.tos.items) |to| {
            const entry = try connections.getOrPutValue(to, LightConnection{});
            const connection = entry.value_ptr;
            connection.connections[connection.connectionsCount] = instruction.from;
            connection.connectionsCount += 1;
        }
    }

    return connections;
}

fn debugConnections(connections: LightConnections) void {
    var iter = connections.iterator();
    while (iter.next()) |item| {
        const key = item.key_ptr.*;
        const value = item.value_ptr.*;

        std.debug.print("{} is connected to {any} {any} {any} {any}\n", .{
            key,
            value.connections[0],
            value.connections[1],
            value.connections[2],
            value.connections[3],
        });
    }
}

fn findCorners(connections: *LightConnections) [4]Id {
    var arr = [4]Id{ -1, -1, -1, -1 };
    var arrPos: usize = 0;

    var iter = connections.iterator();
    while (iter.next()) |entry| {
        const id = entry.key_ptr.*;
        const connectionsCount = entry.value_ptr.connectionsCount;

        if (connectionsCount == 2) {
            arr[arrPos] = id;
            arrPos += 1;
        }
    }

    return arr;
}

fn shortestDistanceTo(connections: *LightConnections, node1: Id, node2: Id, alloc: Allocator) !usize {
    // A quick and dirty implementation of Dijkstra's Algorithm for path finding
    // Adapted from https://www.redblobgames.com/pathfinding/a-star/introduction.html (Apache or MIT licence)

    var frontier = ArrayList(Id).empty;
    defer frontier.deinit(alloc);
    try frontier.append(alloc, node1);

    var came_from = std.AutoHashMap(Id, Id).init(alloc);
    defer came_from.deinit();
    try came_from.put(node1, -1);

    var i: usize = 0;
    while (frontier.items.len != 0) : (i += 1) {
        const current = frontier.orderedRemove(0);

        for (connections.get(current).?.connections) |next| {
            if (next == null) {
                continue;
            }

            if (came_from.contains(next.?)) {
                continue;
            }

            try frontier.append(alloc, next.?);
            try came_from.put(next.?, current);
        }
    }

    var current = node2;
    var count: usize = 0;
    while (current != node1) {
        count += 1;
        current = came_from.get(current).?;
    }

    return count;
}

fn mostCentricNode(connections: *LightConnections, alloc: Allocator) !Id {
    const corners = findCorners(connections);
    var iter = connections.iterator();

    while (iter.next()) |entry| {
        const nodeId = entry.key_ptr.*;

        var distances = [4]?usize{ null, null, null, null };
        for (corners, 0..) |corner, i| {
            distances[i] = try shortestDistanceTo(connections, nodeId, corner, alloc);
        }

        if (distances[0] == distances[1] and distances[1] == distances[2] and distances[2] == distances[3]) {
            return entry.key_ptr.*;
        }
    }

    unreachable;
}

// Problem:
// https://adventofcode.com/2026/day/6
// summary: find the node in the exact middle of a grid,
// as defined by a list of connections.
//
//
// Solution Explanation:
// This solution appplies heuristics to find the node
// "which is exactly in the middle of the grid".
// On an exact square grid with an odd side lenth,
// the centre-most value is by definition equally close to all 4 corners.
// No other point on the grid has this property.
// We can use this to rule out all except one node.
//
// This would not work if the shape was a rectangle,
// nor would it work on a non-odd grid size, neither would it work
// if there were gaps in the grid, or it was not a discrete integer grid.
// However, the problem description heavily implies these constraints do apply
// universally.
//
// Another heusristic used, is that corner nodes can be easily distinguished by
// their count of connections. Each node with two connections must be one of
// the four corners of the grid. If it were not a corner, it would neccecarily
// be touching three (for a geometric edge) or four (for fully enclosed space)
// neighbours. Again, this is only correct due to the precice constraints of
// the given problem. Any gaps, for example, would fraught this approach.

pub fn main() !void {
    var debug_alloc = std.heap.DebugAllocator(.{}){};
    defer _ = debug_alloc.deinit();
    var arena = std.heap.ArenaAllocator.init(debug_alloc.allocator());
    defer _ = arena.deinit();
    const alloc = arena.allocator();

    var instructions = try parseInstructions("input.txt", alloc);
    defer deinitInstructions(&instructions, alloc);
    debugInstructions(instructions);

    var connections = try initConnections(instructions, alloc);
    defer connections.deinit();
    debugConnections(connections);

    const most_centric = try mostCentricNode(&connections, alloc);
    std.debug.print("centre-most node id: {}\n", .{most_centric});
}
