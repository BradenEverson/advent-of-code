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

pub fn main() !void {
    var total: u32 = 0;
    var curr: Waypoint = .r;

    for (input) |char| {
        const instr = Waypoint.fromChar(char) orelse break;
        total += curr.travelTo(instr);
        curr = instr;
    }

    std.debug.print("Total: {}\n", .{total});
}
