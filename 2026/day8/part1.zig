const std = @import("std");

const seed = "gwcsktvn";
const start = 1573;
const len = 16;

// const seed = "abcde";
// const start = 60;
// const len = 8;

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

    std.debug.print("Pwrd: {s}\n", .{gen.items[start - 1 .. start + len - 1]});
}
