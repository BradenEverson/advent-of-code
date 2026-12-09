const std = @import("std");
const input = @embedFile("data/input");

var grid: std.ArrayList([]?Constraint) = .empty;

const Constraint = enum {
    obstacle,
    vertical_trace,
    horizontal_trace,
    seven,
    l,
    f,
    j,
    wall,

    // Generic constraints for pattern mapping
    up_connection,
    down_connection,
    left_connection,
    right_connection,

    up_blocked,
    down_blocked,
    left_blocked,
    right_blocked,
};

pub fn printLine(line: []?Constraint) void {
    for (line) |cons| {
        if (cons) |c| {
            const char: u8 = switch (c) {
                .obstacle => '#',
                .vertical_trace => '|',
                .horizontal_trace => '-',
                .seven => '7',
                .j => 'J',
                .f => 'F',
                .l => 'L',
                else => '.',
            };

            std.debug.print("{c}", .{char});
        } else {
            std.debug.print(".", .{});
        }
    }

    std.debug.print("\n", .{});
}

pub fn constraintFits(a: ?Constraint, b: ?Constraint) bool {
    // B is the mapping, so if a spot in it is null, a can
    // be anything. This is not the same for a, as a must
    // match the pattern of b
    const direct_match = a == b or b == null;

    const connection_match = b == .up_connection and (a == .l or a == .j or a == .vertical_trace) or
        b == .down_connection and (a == .f or a == .seven or a == .vertical_trace) or
        b == .right_connection and (a == .f or a == .l or a == .horizontal_trace) or
        b == .left_connection and (a == .j or a == .seven or a == .horizontal_trace);

    const is_solid = a == .wall or a == .obstacle;

    const blocking_match =
        b == .up_blocked and (is_solid or a == .l or a == .j or a == .horizontal_trace) or
        b == .down_blocked and (is_solid or a == .f or a == .seven or a == .horizontal_trace) or
        b == .left_blocked and (is_solid or a == .seven or a == .j or a == .vertical_trace) or
        b == .right_blocked and (is_solid or a == .l or a == .f or a == .vertical_trace);

    return direct_match or connection_match or blocking_match;
}

const Dir = enum { up, down, left, right };

fn opposite(d: Dir) Dir {
    return switch (d) {
        .up => .down,
        .down => .up,
        .left => .right,
        .right => .left,
    };
}

fn connects(c: Constraint, d: Dir) bool {
    return switch (d) {
        .up => c == .vertical_trace or c == .l or c == .j,
        .down => c == .vertical_trace or c == .f or c == .seven,
        .left => c == .horizontal_trace or c == .j or c == .seven,
        .right => c == .horizontal_trace or c == .l or c == .f,
    };
}

fn pieceConsistent(piece: Constraint, cons: Constraints) bool {
    const sides = [_]struct { d: Dir, n: ?Constraint }{
        .{ .d = .up, .n = cons.up },
        .{ .d = .down, .n = cons.down },
        .{ .d = .left, .n = cons.left },
        .{ .d = .right, .n = cons.right },
    };

    for (sides) |side| {
        const neighbor = side.n orelse continue;
        const neighbor_connects = connects(neighbor, opposite(side.d));

        if (connects(piece, side.d) != neighbor_connects)
            return false;
    }

    return true;
}

const Constraints = struct {
    up: ?Constraint = null,
    down: ?Constraint = null,
    left: ?Constraint = null,
    right: ?Constraint = null,

    pub fn fits(a: Constraints, b: Constraints) bool {
        return constraintFits(a.up, b.up) and
            constraintFits(a.down, b.down) and
            constraintFits(a.left, b.left) and
            constraintFits(a.right, b.right);
    }
};

pub fn get(x: usize, y: usize) ?Constraint {
    if (y >= grid.items.len)
        return .wall;
    if (x >= grid.items[y].len)
        return .wall;

    return grid.items[y][x];
}

pub fn set(x: usize, y: usize, val: Constraint) void {
    grid.items[y][x] = val;
}

pub fn constraints(x: usize, y: usize) Constraints {
    var cons: Constraints = .{};

    if (x == 0) {
        cons.left = .wall;
    } else {
        cons.left = get(x - 1, y);
    }

    if (y == 0) {
        cons.up = .wall;
    } else {
        cons.up = get(x, y - 1);
    }

    cons.right = get(x + 1, y);
    cons.down = get(x, y + 1);

    return cons;
}

const DeductionMapping = struct {
    cons: Constraints,
    maps_to: Constraint,
};

const known_mappings: []const DeductionMapping = &[_]DeductionMapping{
    // Top left corner
    .{
        .cons = Constraints{
            .up = .wall,
            .left = .wall,
        },
        .maps_to = .f,
    },
    // Bottom left corner
    .{
        .cons = Constraints{
            .down = .wall,
            .left = .wall,
        },
        .maps_to = .l,
    },
    // Top right corner
    .{
        .cons = Constraints{
            .up = .wall,
            .right = .wall,
        },
        .maps_to = .seven,
    },
    // Bottom right corner
    .{
        .cons = Constraints{
            .down = .wall,
            .right = .wall,
        },
        .maps_to = .j,
    },

    // When there is something over there we gotta connect to
    .{
        .cons = Constraints{
            .left = .right_connection,
            .right = .left_connection,
        },
        .maps_to = .horizontal_trace,
    },
    .{
        .cons = Constraints{
            .up = .down_connection,
            .down = .up_connection,
        },
        .maps_to = .vertical_trace,
    },

    // Obstacles
    .{
        .cons = Constraints{
            .left = .left_blocked,
            .up = .up_blocked,
        },
        .maps_to = .f,
    },

    .{
        .cons = Constraints{
            .right = .right_blocked,
            .up = .up_blocked,
        },
        .maps_to = .seven,
    },

    .{
        .cons = Constraints{
            .right = .right_blocked,
            .down = .down_blocked,
        },
        .maps_to = .j,
    },

    .{
        .cons = Constraints{
            .left = .left_blocked,
            .down = .down_blocked,
        },
        .maps_to = .l,
    },

    .{
        .cons = Constraints{
            .up = .up_blocked,
            .down = .down_blocked,
        },
        .maps_to = .horizontal_trace,
    },
    .{
        .cons = Constraints{
            .left = .left_blocked,
            .right = .right_blocked,
        },
        .maps_to = .vertical_trace,
    },
};

const CornerMapping = struct {
    cons: Constraints,
    candidates: []const Constraint,
};

const corner_mappings: []const CornerMapping = &[_]CornerMapping{
    .{ .cons = .{ .up = .down_connection, .left = .right_connection }, .candidates = &.{.j} },
    .{ .cons = .{ .up = .down_connection, .right = .left_connection }, .candidates = &.{.l} },
    .{ .cons = .{ .down = .up_connection, .left = .right_connection }, .candidates = &.{.seven} },
    .{ .cons = .{ .down = .up_connection, .right = .left_connection }, .candidates = &.{.f} },

    .{ .cons = .{ .up = .down_connection, .down = .down_blocked }, .candidates = &.{ .l, .j } },
    .{ .cons = .{ .down = .up_connection, .up = .up_blocked }, .candidates = &.{ .f, .seven } },
    .{ .cons = .{ .left = .right_connection, .right = .right_blocked }, .candidates = &.{ .j, .seven } },
    .{ .cons = .{ .right = .left_connection, .left = .left_blocked }, .candidates = &.{ .l, .f } },
};

fn onlyConsistent(candidates: []const Constraint, cons: Constraints) ?Constraint {
    var found: ?Constraint = null;
    for (candidates) |piece| {
        if (!pieceConsistent(piece, cons))
            continue;
        if (found != null)
            return null;
        found = piece;
    }
    return found;
}

/// Returns true if we changed something, orelse false
pub fn deduce(x: usize, y: usize) bool {
    const val = get(x, y);
    if (val != null)
        return false;

    const cons = constraints(x, y);
    for (known_mappings) |mapping| {
        if (cons.fits(mapping.cons) and pieceConsistent(mapping.maps_to, cons)) {
            set(x, y, mapping.maps_to);
            return true;
        }
    }

    for (corner_mappings) |mapping| {
        if (!cons.fits(mapping.cons))
            continue;
        if (onlyConsistent(mapping.candidates, cons)) |piece| {
            set(x, y, piece);
            return true;
        }
    }

    return false;
}

/// Base print time of a trace tile in microseconds. Empty spots and
/// obstacles aren't printed.
fn baseTime(c: ?Constraint) u64 {
    const tile = c orelse return 0;
    return switch (tile) {
        .vertical_trace => 2,
        .horizontal_trace => 3,
        .f => 5,
        .seven => 7,
        .l => 11,
        .j => 13,
        else => 0,
    };
}

fn timeOf(x: usize, y: usize) u64 {
    const factor: u64 = 1 + @as(u64, y) + 1000 * @as(u64, x);
    return baseTime(grid.items[y][x]) * factor;
}

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;

    defer {
        for (grid.items) |line|
            alloc.free(line);
        grid.deinit(alloc);
    }

    var lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| {
        const constraint_line = try alloc.alloc(?Constraint, line.len);

        for (line, 0..) |spot, i| {
            const thing: ?Constraint = switch (spot) {
                '.' => null,
                'J' => .j,
                '7' => .seven,
                'F' => .f,
                'L' => .l,
                '#' => .obstacle,
                '|' => .vertical_trace,
                '-' => .horizontal_trace,
                else => null,
            };

            constraint_line[i] = thing;
        }

        try grid.append(alloc, constraint_line);
    }

    var changed = true;
    while (changed) {
        changed = false;

        for (0..grid.items.len) |y| {
            for (0..grid.items[y].len) |x| {
                changed |= deduce(x, y);
            }
        }
    }

    for (grid.items) |line|
        printLine(line);

    var time: u64 = 0;

    for (0..grid.items.len) |y| {
        for (0..grid.items[y].len) |x| {
            time += timeOf(x, y);
        }
    }

    std.debug.print("Time: {}\n", .{time});
}
