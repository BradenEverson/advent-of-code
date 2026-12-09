const std = @import("std");
const input = @embedFile("data/test");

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
};

pub fn constraintFits(a: ?Constraint, b: ?Constraint) bool {
    return a == b or (a == null and b != .wall) or (b == null and a != .wall);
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
};

/// Returns true if we changed something, orelse false
pub fn deduce(x: usize, y: usize) bool {
    const val = get(x, y);
    if (val != null)
        return false;

    const cons = constraints(x, y);
    for (known_mappings) |mapping| {
        if (cons.fits(mapping.cons)) {
            set(x, y, mapping.maps_to);
            return true;
        }
    }

    return false;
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
                '-' => .vertical_trace,
                '|' => .horizontal_trace,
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
        std.debug.print("{any}\n", .{line});
}
