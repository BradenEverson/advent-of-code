const std = @import("std");
const input = @embedFile("data/input");

// Hmmm okay this one is weird
//
// My first idea is the just do it recursively,
// I've got a feeling that part2 is gonna be like
// an insanely large number, so memoization probs

fn toOctal(n: u32) u32 {
    var x = n;
    var result: u64 = 0;
    var place: u64 = 1;
    while (x > 0) : (x /= 8) {
        result += @as(u64, x % 8) * place;
        place *= 10;
    }
    return std.math.cast(u32, result).?;
}

pub fn replace(in: u32, from: u32, to: u32) u32 {
    var mutate = in;
    var ret: u32 = 0;

    var place: u32 = 1;

    var val = @mod(mutate, 10);
    if (val == from)
        val = to;

    ret += val * place;
    place *= 10;
    mutate /= 10;

    while (mutate != 0) {
        val = @mod(mutate, 10);
        if (val == from)
            val = to;

        ret += val * place;
        place *= 10;
        mutate /= 10;
    }

    return ret;
}

pub const Button = union(enum) {
    append: u32,
    multiply: u32,
    divide: u32,
    replace: struct { from: u32, to: u32 },
    oct,
    backspace,

    pub fn apply(button: Button, in: u32) u32 {
        return switch (button) {
            .append => |val| (in * 10) + val,
            .multiply => |val| in * val,
            .divide => |val| @divFloor(in, val),
            .replace => |r| replace(in, r.from, r.to),
            .oct => toOctal(in),
            .backspace => in / 10,
        };
    }

    pub fn fromStr(str: []const u8) ?Button {
        if (std.mem.find(u8, str, "[oct]") != null) {
            return .oct;
        } else if (std.mem.find(u8, str, "[bksp]") != null) {
            return .backspace;
        } else switch (str[1]) {
            '*' => {
                const num = @as(u32, str[2] - '0');
                return .{ .multiply = num };
            },
            '/' => {
                const num = @as(u32, str[2] - '0');
                return .{ .divide = num };
            },
            else => {
                if (str.len > 3) {
                    const from = @as(u32, str[1] - '0');
                    const to = @as(u32, str[4] - '0');
                    return .{ .replace = .{ .from = from, .to = to } };
                } else {
                    return .{ .append = str[1] - '0' };
                }
            },
        }
    }
};

var buttons: std.ArrayList(Button) = .empty;
var numbers: std.AutoHashMapUnmanaged(u32, void) = .empty;

const MAX_DEPTH: u32 = 3;

pub fn combinations(alloc: std.mem.Allocator, depth: u32, curr: u32) !void {
    try numbers.put(alloc, curr, {});

    if (depth == MAX_DEPTH)
        return;

    for (buttons.items) |button| {
        const new = button.apply(curr);
        try combinations(alloc, depth + 1, new);
    }
}

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;
    defer buttons.deinit(alloc);
    defer numbers.deinit(alloc);

    var lines = std.mem.tokenizeAny(u8, input, " ");

    while (lines.next()) |line| {
        if (Button.fromStr(line)) |button| {
            std.debug.print("{}\n", .{button});
            try buttons.append(alloc, button);
        }
    }

    try combinations(alloc, 0, 0);

    var sum: u32 = 0;

    var vals = numbers.keyIterator();
    while (vals.next()) |val| {
        sum += val.*;
    }

    std.debug.print("{}\n", .{sum});
}
