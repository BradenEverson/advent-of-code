const std = @import("std");

// const seed = "123456789";
// const start = 600;
// const len = 16;

const seed = "abcde";
const start = 100000000;
const len = 8;

// Here's an idea

pub fn levelAt(idx: usize) usize {
    var level: usize = 0;

    var s: usize = 0;

    while (idx > s + level) {
        level += 1;
        s += level;
    }

    return level;
}

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;

    var gen: std.ArrayList(u8) = .empty;
    defer gen.deinit(alloc);

    try gen.appendSlice(alloc, seed);

    var ptr: usize = 0;

    while (gen.items.len < start + len) {
        const s = ptr + ptr;
        for (0..ptr + 1) |i| {
            try gen.append(alloc, gen.items[s - i]);
        }

        ptr += 1;
    }
}
