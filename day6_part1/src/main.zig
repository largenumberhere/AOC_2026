const std = @import("std");
const aoc = @import("aoc.zig");

// https://adventofcode.com/2026/day/6
//
// 7-8
// 6-9,8
// 1-4,6
// 5-7,6,2
// 9-2,4
// 3-1
// 8-3
//
// 4--9--2
// |  |  |
// 1--6--5
// |  |  |
// 3--8--7

const Direction = enum {
    None,
    North,
    East,
    South,
    West,
};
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

// connectionOrientations: [4]Orientation = [4]Orientation{ Orientation{}, Orientation{}, Orientation{}, Orientation{} },

fn findConnectionIndexTo(root: Id, other: Id, all_connections: *LightConnections) ?usize {
    const rootC = all_connections.getPtr(root).?;
    for (0..rootC.connectionsCount) |i| {
        if (rootC.connections[i] == other) {
            return i;
        }
    }

    return null;
}

// const Vector2 = struct {
//     x: f32 = 0,
//     y: f32 = 0,
// };

// // the orientation of a node's edges
// const NodeOrientation = [4]Vector2;

// //            x
// //        -1  0  1
// //      ---|--|--|-
// //      |
// //   -1 --    |
// // y  0 -- -- o --
// //    1 --    |
// //      |
// const defaultNodeOrientation: [4]Vector2 = .{
//     Vector2{ .x = 0, .y = -1 },
//     Vector2{ .x = 1, .y = 0 },
//     Vector2{ .x = 0, .y = 1 },
//     Vector2{ .x = -1, .y = 0 },
// };

// // c1 and c2 should have a connection in common
// // place b south of a
// fn resolvePair(a: Id, b: Id, all_connections: *LightConnections, alloc: Allocator) void {
//     _ = a;
//     _ = b;
//     _ = all_connections;
//     _ = alloc;

//     // const indexAToB = findConnectionIndexTo(a, b, all_connections).?;
//     // const indexBToA = findConnectionIndexTo(b, a, all_connections).?;

//     // rotate b

//     // rotate b

//     // rotate b

//     // flip b

//     // rotate b

//     // rotate b

//     // rotate b

//     return;
// }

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

fn bridgeEdgeNodes(node1: Id, node2: Id, connections: *LightConnections, alloc: Allocator) !NodePath {
    // https://www.redblobgames.com/pathfinding/a-star/introduction.html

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

            if (connections.get(next.?).?.connectionsCount > 3) {
                // stick to the edge at all times
                continue;
            }

            try frontier.append(alloc, next.?);
            try came_from.put(next.?, current);
        }
    }

    var current = node2;
    var path = NodePath.init(alloc);
    while (current != node1) {
        try path.append(alloc, current);
        current = came_from.get(current).?;
    }

    try path.append(alloc, node1);

    return path;
}

const NodePath = struct {
    nodeIds: Autohashmap(Id, void),
    list: ArrayList(Id),

    fn append(self: *NodePath, alloc: Allocator, value: Id) !void {
        try self.list.append(alloc, value);
        try self.nodeIds.put(value, {});
    }

    fn init(alloc: Allocator) NodePath {
        return NodePath{
            .nodeIds = Autohashmap(Id, void).init(alloc),
            .list = ArrayList(Id).empty,
        };
    }

    fn deinit(self: *NodePath, alloc: *Allocator) void {
        self.nodeIds.deinit();
        self.list.deinit(alloc);
    }

    fn debug(self: *const NodePath) void {
        for (self.list.items) |item| {
            std.debug.print("{} ->", .{item});
        }
        std.debug.print("\n", .{});
    }
};

const Autohashmap = std.AutoHashMap;
fn findGeometricEdges(connections: *LightConnections, alloc: Allocator) !ArrayList(NodePath) {
    const corners = findCorners(connections);

    var valid_edges = ArrayList(NodePath).empty;
    for (0..4) |i| {
        for (0..4) |j| {
            if (i == j) {
                continue;
            }

            const corner1 = corners[i];
            const corner2 = corners[j];

            const path = try bridgeEdgeNodes(corner1, corner2, connections, alloc);
            var corners_count: usize = 0;
            for (path.list.items) |node| {
                if (connections.get(node).?.connectionsCount == 2) {
                    corners_count += 1;
                }
            }

            if (corners_count <= 2) {
                try valid_edges.append(alloc, path);
            }
        }
    }

    return valid_edges;
}

fn distanceTo(connections: *LightConnections, node1: Id, node2: Id, alloc: Allocator) !usize {
    // https://www.redblobgames.com/pathfinding/a-star/introduction.html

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
    var path = NodePath.init(alloc);
    var count: usize = 0;
    while (current != node1) {
        count += 1;
        try path.append(alloc, current);
        current = came_from.get(current).?;
    }

    try path.append(alloc, node1);

    return count;
}

fn mostCentricNode(connections: *LightConnections, alloc: Allocator) !Id {
    const corners = findCorners(connections);
    var iter = connections.iterator();

    while (iter.next()) |entry| {
        const nodeId = entry.key_ptr.*;

        var distances = [4]?usize{ null, null, null, null };
        for (corners, 0..) |corner, i| {
            distances[i] = try distanceTo(connections, nodeId, corner, alloc);
        }

        if (distances[0] == distances[1] and distances[1] == distances[2] and distances[2] == distances[3]) {
            return entry.key_ptr.*;
        }
    }

    unreachable;
}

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

    // const cornerIds = findCorners(&connections);

    // var edges = try findGeometricEdges(&connections, alloc);
    // defer edges.deinit(alloc);

    // var pair: ?[2]NodePath = null;
    // var i: usize = 0;
    // var foundPair = false;
    // var pairMatch: ?Id = null;
    // while (i < edges.items.len) : (i += 1) {
    //     var j: usize = 0;
    //     while (j < edges.items.len) : (j += 1) {
    //         if (i == j) {
    //             continue;
    //         }

    //         const leftNodes = edges.items[i];
    //         const rightNodes = edges.items[j];

    //         std.debug.assert(leftNodes.list.items.len == rightNodes.list.items.len);

    //         for (0..leftNodes.list.items.len) |k| {
    //             if (rightNodes.nodeIds.contains(leftNodes.list.items[k])) {
    //                 pair = [2]NodePath{ leftNodes, rightNodes };
    //                 pairMatch = leftNodes.list.items[k];
    //                 foundPair = true;
    //             }
    //             if (foundPair) {
    //                 break;
    //             }
    //         }

    //         if (foundPair) {
    //             break;
    //         }
    //     }

    //     if (foundPair) {
    //         break;
    //     }
    // }

    // std.debug.assert(foundPair);

    // std.debug.print("found edges connected by {any}:\n", .{pairMatch});
    // for (pair.?) |edge| {
    //     edge.debug();
    // }

    const mostConnected = try mostCentricNode(&connections, alloc);
    std.debug.print("mostConnected: {}\n", .{mostConnected});
}
