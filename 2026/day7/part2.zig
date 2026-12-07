const std = @import("std");
const input = @embedFile("data/input");

// I was BORN to do this problem, it a DAG baby
//
// Go through each line and represent the graph
// as a hashmap that connects to a tagged union
// for coordinate, between, or offset
//
// Then once we pass through, we can recursively
// find the location of SHOVEL

const Coord = struct {
    x: i32,
    y: i32,

    pub fn between(a: Coord, b: Coord) Coord {
        return .{ .x = @divFloor((a.x + b.x), 2), .y = @divFloor((a.y + b.y), 2) };
    }

    pub fn offset(a: Coord, o: Coord) Coord {
        return .{ .x = a.x + o.x, .y = a.y + o.y };
    }
};

const Instruction = union(enum) {
    at: struct { i32, i32 },
    offset: struct { []const u8, i32, i32 },
    between: struct { []const u8, []const u8 },

    pub fn getLocation(instr: Instruction) ?Coord {
        switch (instr) {
            .at => |at| return .{ .x = at.@"0", .y = at.@"1" },
            .offset => |offset| {
                const from = instructions.get(offset.@"0") orelse return null;
                const loc = getLocation(from) orelse return null;
                const off = Coord{ .x = offset.@"1", .y = offset.@"2" };
                return loc.offset(off);
            },
            .between => |offset| {
                const a = instructions.get(offset.@"0") orelse return null;
                const b = instructions.get(offset.@"1") orelse return null;

                const a_loc = getLocation(a) orelse return null;
                const b_loc = getLocation(b) orelse return null;

                return a_loc.between(b_loc);
            },
        }
    }

    pub fn parse(str: []const u8) ?Instruction {
        var iter = std.mem.tokenizeAny(u8, str, " ");

        const start = iter.next() orelse return null;

        if (std.mem.eql(u8, start, "at")) {
            // at instr
            const coords = iter.next() orelse return null;
            const split = std.mem.find(u8, coords, ",") orelse return null;

            const x = coords[0..split];
            const y = coords[split + 1 ..];

            return .{
                .at = .{
                    std.fmt.parseInt(i32, x, 10) catch return null,
                    std.fmt.parseInt(i32, y, 10) catch return null,
                },
            };
        } else if (std.mem.eql(u8, start, "between")) {
            // between instr
            const a = iter.next() orelse return null;
            _ = iter.next();
            const b = iter.next() orelse return null;

            return .{ .between = .{ a, b } };
        } else {
            // from instr
            const split = std.mem.find(u8, start, ",") orelse return null;

            const x = start[0..split];
            const y = start[split + 1 ..];

            const x_offset = std.fmt.parseInt(i32, x, 10) catch return null;
            const y_offset = std.fmt.parseInt(i32, y, 10) catch return null;

            _ = iter.next();
            const from = iter.next() orelse return null;

            return .{ .offset = .{ from, x_offset, y_offset } };
        }
    }
};

var instructions: std.StringHashMapUnmanaged(Instruction) = .empty;

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;
    defer instructions.deinit(alloc);

    var lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| {
        const name_len = std.mem.find(u8, line, " ").?;
        const name = line[0..name_len];

        // std.debug.print("{s}\n", .{name});
        // std.debug.print("{s}\n\n", .{line[name_len + 4 ..]});

        if (Instruction.parse(line[name_len + 4 ..])) |instr| {
            // std.debug.print("{}\n", .{instr});
            try instructions.put(alloc, name, instr);
        }
    }

    var instrs = instructions.iterator();
    while (instrs.next()) |instr| {
        if (instr.value_ptr.getLocation()) |loc|
            std.debug.print("{s},{},{}\n", .{ instr.key_ptr.*, loc.x, loc.y });
    }
}
