const std = @import("std");

const seed = "gwcsktvn";
const start = 100000000000000 + 1573;
const len = 16;

// const seed = "abcde";
// const start = 100000000000000 + 60;
// const len = 8;

pub fn levelAt(idx: usize) usize {
    var level: usize = 0;

    var s: usize = 0;

    while (idx > s + level) {
        level += 1;
        s += level;
    }

    return level;
}

pub fn levelSum(level: usize) usize {
    var res: usize = 0;
    for (0..level) |i| {
        res += i + 1;
    }

    return res;
}

pub fn levelIdx(idx: usize) usize {
    return idx - levelSum(levelAt(idx));
}

pub fn levelSize(level: usize) usize {
    return level + 1;
}

pub fn charAt(idx: usize) u8 {
    // Our base case
    if (idx < seed.len)
        return seed[idx];

    // our not so base case
    // get the level, that's the starting idx
    // of that level as a whole. Then from there
    // you add on a reverse of the level size to
    // get the sub index thing? Idk maybe that'll work

    const level = levelAt(idx - seed.len);
    const size = levelSize(level);
    const level_idx = levelIdx(idx - seed.len);

    return charAt(level + (size - level_idx - 1));
}

pub fn main(init: std.process.Init) !void {
    // for (0..10) |i| {
    //     std.debug.print("{}\n", .{levelIdx(i)});
    // }
    const alloc = init.gpa;

    var gen: std.ArrayList(u8) = .empty;
    defer gen.deinit(alloc);

    try gen.appendSlice(alloc, seed);

    for (start - 1..start - 1 + len) |i| {
        std.debug.print("{c}", .{charAt(i)});
    }
    std.debug.print("\n", .{});
}
