const std = @import("std");
const mvzr = @import("mvzr");

pub fn readFileToString(alloc: std.mem.Allocator, path: []const u8) ![]u8 {
    var pwd = std.fs.cwd();
    const file = try pwd.openFile(path, std.fs.File.OpenFlags{});
    defer file.close();
    const str = try file.readToEndAlloc(alloc, std.math.maxInt(usize));

    return str;
}

pub fn regexMatches(pattern: []const u8, string: []const u8, alloc: std.mem.Allocator) !std.ArrayList([]u8) {
    const regex = mvzr.compile(pattern).?;
    var iter = regex.iterator(string);
    var list = std.ArrayList([]u8).empty;
    while (iter.next()) |match| {
        const slice = match.slice;
        const matchCopy = try alloc.dupe(u8, slice);
        try list.append(alloc, matchCopy);
    }

    return list;
}

pub fn lines(string: []const u8, alloc: std.mem.Allocator) !std.ArrayList([]u8) {
    var list = std.ArrayList([]u8).empty;
    var lines_iter = std.mem.splitScalar(u8, string, '\n');
    while (lines_iter.next()) |line| {
        const line_copy = try alloc.dupe(u8, line);
        try list.append(alloc, line_copy);
    }

    return list;
}

pub fn containsNonWhitespace(string: []const u8) bool {
    for (string) |chr| {
        if (!std.ascii.isWhitespace(chr)) {
            return true;
        }
    }

    return false;
}

pub fn readFileLinesToStrings(alloc: std.mem.Allocator, path: []const u8, list: *std.ArrayList([]u8)) !void {
    const string = try readFileToString(alloc, path);
    defer alloc.free(string);

    var lines_iter = std.mem.splitScalar(u8, string, '\n');
    while (lines_iter.next()) |line| {
        const line_copy = try alloc.dupe(u8, line);
        try list.append(alloc, line_copy);
    }
}
