const std = @import("std");
const input = @embedFile("data/input");

pub const Waypoint = enum(u32) {
    r,
    o,
    y,
    g,
    b,
    v,

    pub fn fromChar(ch: u8) ?Waypoint {
        return switch (ch) {
            'r' => .r,
            'o' => .o,
            'y' => .y,
            'g' => .g,
            'b' => .b,
            'v' => .v,
            else => null,
        };
    }

    pub fn travelTo(wp: Waypoint, to: Waypoint) u32 {
        const wp_i: u32 = @backingInt(wp);
        const to_i: u32 = @backingInt(to);

        if (wp_i >= to_i) {
            return 6 - (wp_i - to_i);
        } else {
            return to_i - wp_i;
        }
    }
};

pub fn findBestFuture(curr: *Waypoint, program: []u8) u32 {
    var best: usize = 0;
    var best_score: u32 = 0;

    for (program, 0..) |char, i| {
        const instr = Waypoint.fromChar(char).?;
        const score = curr.travelTo(instr);

        if (score > best_score) {
            best = i;
            best_score = score;
        }
    }

    const tmp = program[0];
    program[0] = program[best];
    program[best] = tmp;

    curr.* = Waypoint.fromChar(program[0]).?;

    return best_score;
}

pub fn main() !void {
    var p: [input.len]u8 = input.*;
    var program: []u8 = p[0 .. input.len - 1];

    var total: u32 = 0;
    var curr: Waypoint = .r;

    while (program.len != 0) {
        total += findBestFuture(&curr, program);
        program = program[1..];
    }

    std.debug.print("Total: {}\n", .{total});
}
