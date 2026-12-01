const std = @import("std");
const input = @embedFile("data/input");
const Allocator = std.mem.Allocator;

const Entry = struct {
    val: i32,
    freq: usize = 0,
};

pub fn insertOrInc(alloc: Allocator, al: *std.ArrayList(Entry), val: i32) !void {
    for (al.items) |*entry| {
        if (entry.val == val) {
            entry.freq += 1;
            return;
        }
    }

    try al.append(alloc, .{ .val = val });
}

pub fn maxPop(al: *std.ArrayList(Entry)) i32 {
    var max: usize = std.math.maxInt(usize);
    var best_idx: usize = 0;

    for (al.items, 0..) |entry, i| {
        if (entry.freq < max) {
            max = entry.freq;
            best_idx = i;
        }
    }

    return al.orderedRemove(best_idx).val;
}

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;

    var lines = std.mem.tokenizeAny(u8, input, "\n");

    var frequencies: std.ArrayList(Entry) = .empty;
    defer frequencies.deinit(alloc);

    while (lines.next()) |line| {
        const val = std.fmt.parseInt(i32, line, 10) catch @panic("Malformed Input :(");

        try insertOrInc(alloc, &frequencies, val);
    }

    var prod: i32 = 1;

    for (0..3) |_| {
        const max = maxPop(&frequencies);
        std.debug.print("{d}\n", .{max});
        prod *= max;
    }

    std.debug.print("{d}\n", .{prod});
}
