const std = @import("std");
const aoc = @import("aoc.zig");

const Ivec2 = struct {
    const Int = i16;
    x: Int,
    y: Int,

    fn eql(self: *const Ivec2, other: *const Ivec2) bool {
        return self.x == other.x and self.y == other.y;
    }
};

const Tree = Ivec2;
const Trees = std.ArrayList(Tree);

const maxSizeX = 1000;
const maxSizeY = 1000;
const TreesByY = std.ArrayList(std.ArrayList(Tree));
const emptyTree = Tree{ .x = -1, .y = -1 };

pub fn main() !void {
    var debug_alloc = std.heap.DebugAllocator(.{}){};
    defer _ = debug_alloc.deinit();
    var arena = std.heap.ArenaAllocator.init(debug_alloc.allocator());
    defer _ = arena.deinit();
    const alloc = arena.allocator();

    const lines = try aoc.lines(std.mem.trim(
        u8,
        try aoc.readFileToString(
            alloc,
            "input.txt",
        ),
        " \r",
    ), alloc);

    var trees = Trees.empty;
    for (lines.items, 0..) |line, y| {
        if (!aoc.containsNonWhitespace(line)) {
            continue;
        }

        for (line, 0..) |chr, x| {
            if (chr == '#') {
                try trees.append(alloc, Ivec2{ .x = @intCast(x), .y = @intCast(y) });
            }
        }
    }

    for (lines.items, 0..) |line, y| {
        if (!aoc.containsNonWhitespace(line)) {
            continue;
        }

        for (line, 0..) |chr, x| {
            if (chr == '#') {
                var found = false;
                for (trees.items) |tree| {
                    if (tree.x == x and tree.y == y) {
                        found = true;
                    }
                }

                std.debug.assert(found);

                std.debug.assert(maxSizeX > x);
                std.debug.assert(maxSizeX > y);
            }
        }
    }

    // create a list of lists
    var treesByY = TreesByY.empty;
    for (0..maxSizeY) |_| {
        var list = Trees.empty;

        try list.appendNTimes(
            alloc,
            emptyTree,
            maxSizeX,
        );

        try treesByY.append(alloc, list);
    }

    // fill out the list of lists
    for (0..maxSizeX) |x| {
        for (0..maxSizeY) |y| {
            const maybeTree = Ivec2{ .x = @intCast(x), .y = @intCast(y) };
            var wasTree = false;
            for (trees.items) |tree| {
                if (tree.x == x and tree.y == y) {
                    // maybeTree = tree;
                    wasTree = true;
                }
            }
            if (!wasTree) {
                continue;
            }

            treesByY.items[y].items[x] = maybeTree;
        }
    }

    // ensure the list of lists are correct
    for (0..maxSizeX) |x| {
        for (0..maxSizeY) |y| {
            var wasTree = false;
            for (trees.items) |tree| {
                if (tree.x == x and tree.y == y) {
                    // maybeTree = tree;
                    wasTree = true;
                }
            }

            const byY = treesByY.items[y].items[x];

            if (wasTree) {
                std.debug.assert(byY.x == x);
                std.debug.assert(byY.y == y);
            } else {
                std.debug.assert(byY.x == -1 and byY.y == -1);
            }
        }
    }

    const Square = struct {
        points: [4]Tree,
    };
    var squares = std.ArrayList(Square).empty;

    // todo: flatten the lists so that -1, -1 trees aren't stored?
    const all = trees;
    for (all.items) |tree| {
        const maxSize = if (maxSizeX > maxSizeY) maxSizeX else maxSizeY;
        var size: usize = 1;
        while (true) : (size += 1) {
            if (size + @as(usize, @intCast(tree.x)) >= maxSize or
                size + @as(usize, @intCast(tree.y)) >= maxSize)
            {
                break;
            }

            const p1 = tree;
            const p2 = Tree{ .x = tree.x + @as(Ivec2.Int, @intCast(size)), .y = tree.y };
            const p3 = Tree{ .x = tree.x, .y = tree.y + @as(Ivec2.Int, @intCast(size)) };
            const p4 = Tree{ .x = tree.x + @as(Ivec2.Int, @intCast(size)), .y = tree.y + @as(Ivec2.Int, @intCast(size)) };

            const p1Exists = !treesByY.items[@intCast(p1.y)].items[@intCast(p1.x)].eql(&emptyTree);
            const p2Exists = !treesByY.items[@intCast(p2.y)].items[@intCast(p2.x)].eql(&emptyTree);
            const p3Exists = !treesByY.items[@intCast(p3.y)].items[@intCast(p3.x)].eql(&emptyTree);
            const p4Exists = !treesByY.items[@intCast(p4.y)].items[@intCast(p4.x)].eql(&emptyTree);

            if (!(p1Exists and p2Exists and p3Exists and p4Exists)) {
                continue;
            }

            try squares.append(alloc, Square{ .points = [_]Tree{ p1, p2, p3, p4 } });
        }
    }

    for (0..squares.items.len) |i| {
        for (0..squares.items.len) |j| {
            if (i == j) {
                continue;
            }

            const left = squares.items[i];
            const right = squares.items[j];

            var countEqual: usize = 0;
            for (left.points) |l| {
                for (right.points) |r| {
                    if (l.eql(&r)) {
                        countEqual += 1;
                    }
                }
            }

            std.debug.assert(countEqual < 4);
        }
    }

    std.debug.print("squares count: {}\n", .{squares.items.len});
    for (squares.items) |square| {
        const p1 = square.points[0];
        const p4 = square.points[3];
        std.debug.print("square ({any}) ({any})\n", .{ p1, p4 });
    }
}
