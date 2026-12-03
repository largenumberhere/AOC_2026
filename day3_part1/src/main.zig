const std = @import("std");
const aoc = @import("aoc.zig");
const Uvec2 = struct {
    x: i8,
    y: i8,

    fn eql(self: *const Uvec2, other: *const Uvec2) bool {
        return self.x == other.x and self.y == other.y;
    }
};

const Tree = Uvec2;
const Trees = std.ArrayList(Tree);

const maxX = 100;
const maxY = 100;
const TreesByX = std.ArrayList(std.ArrayList(Tree));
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
            "sample_input.txt",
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
                try trees.append(alloc, Uvec2{ .x = @intCast(x), .y = @intCast(y) });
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

                std.debug.assert(maxX > x);
                std.debug.assert(maxX > y);
            }
        }
    }

    // create a list of lists
    var tressByX = TreesByX.empty;
    for (0..maxX) |_| {
        var list = Trees.empty;
        try list.appendNTimes(
            alloc,
            emptyTree,
            maxY,
        );

        try tressByX.append(alloc, list);
    }

    var treesByY = TreesByY.empty;
    for (0..maxY) |_| {
        var list = Trees.empty;

        try list.appendNTimes(
            alloc,
            emptyTree,
            maxX,
        );

        try treesByY.append(alloc, list);
    }

    // fill out the list of lists
    for (0..maxX) |x| {
        for (0..maxY) |y| {
            const maybeTree = Uvec2{ .x = @intCast(x), .y = @intCast(y) };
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

            const yValues = &treesByY.items[y];
            yValues.items[x] = maybeTree;

            const xValues = &tressByX.items[x];
            xValues.items[y] = maybeTree;
        }
    }

    // ensure the list of lists are correct
    for (0..maxX) |x| {
        for (0..maxY) |y| {
            var wasTree = false;
            for (trees.items) |tree| {
                if (tree.x == x and tree.y == y) {
                    // maybeTree = tree;
                    wasTree = true;
                }
            }

            const byX = tressByX.items[x].items[y];
            const byY = treesByY.items[y].items[x];

            if (wasTree) {
                std.debug.assert(byX.x == x);
                std.debug.assert(byX.y == y);
                std.debug.assert(byY.x == x);
                std.debug.assert(byY.y == y);
            } else {
                std.debug.assert(byX.x == -1 and byX.y == -1);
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
        const tree1 = tree;

        const inSameRow = &treesByY.items[@intCast(tree1.y)];
        const inSameColumn = &tressByX.items[@intCast(tree1.x)];

        const rowMin = @as(usize, @intCast(tree1.y)) + 1;
        for (rowMin..inSameRow.items.len) |inSameRowI| {
            const rowItem2 = inSameRow.items[inSameRowI];

            const colMin = @as(usize, @intCast(tree.x)) + 1;
            for (colMin..inSameColumn.items.len) |inSameColumnI| {
                const colItem3 = inSameColumn.items[inSameColumnI];
                // for ( inSameColumn.items) |colItem| {
                if (rowItem2.eql(&emptyTree) or colItem3.eql(&emptyTree)) {
                    continue;
                }

                // can't use points more than once
                if (rowItem2.eql(&colItem3) or rowItem2.eql(&tree1) or colItem3.eql(&tree1)) {
                    continue;
                }

                // from this point on we can assume that these valid points make up
                // a partial rectangle:
                //
                //  1.....2
                //  .......
                //  3.....P
                //
                // 1 is tree1
                // 2 is rowItem
                // 3 is colItem
                // and `P` is the only missing point.
                // If P exists, it will have the same x as `3` and the same y as 2
                // We can use that to quickly perform a lookup

                const maybePoint4 = treesByY.items[@intCast(colItem3.y)].items[@intCast(rowItem2.x)];
                if (maybePoint4.eql(&emptyTree)) {
                    continue;
                }

                // make sure we've got a square, not just a rectangle
                const w1 = rowItem2.x - tree1.x;
                const w2 = maybePoint4.x - colItem3.x;

                const h1 = colItem3.y - tree1.y;
                const h2 = maybePoint4.y - rowItem2.y;
                if (w1 != w2 or h1 != h2 or w1 != h1) {
                    continue;
                }

                // we have an exact square
                try squares.append(
                    alloc,
                    Square{ .points = [4]Tree{
                        tree1,
                        rowItem2,
                        colItem3,
                        maybePoint4,
                    } },
                );
            }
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
