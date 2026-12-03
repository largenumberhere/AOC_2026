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

    for (lines.items, 0..) |line, y| {
        if (!aoc.containsNonWhitespace(line)) {
            continue;
        }

        for (line, 0..) |chr, x| {
            const treeSymbol = '#';
            if (chr != treeSymbol) {
                continue;
            }

            treesByY.items[y].items[x] = Tree{
                .x = @intCast(x),
                .y = @intCast(y),
            };
        }
    }

    const Square = struct {
        points: [4]Tree,
    };

    var squares = std.ArrayList(Square).empty;
    for (treesByY.items) |treesRow| {
        for (treesRow.items) |tree| {
            if (tree.eql(&emptyTree)) {
                continue;
            }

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
    }

    std.debug.print("squares count: {}\n", .{squares.items.len});
}
