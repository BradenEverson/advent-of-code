const std = @import("std");
const input = @embedFile("data/input");

const Coord = struct {
    x: i32,
    y: i32,

    fn transform(a: Coord, d: Coord) Coord {
        return .{ .x = a.x + d.x, .y = a.y + d.y };
    }

    fn dist(a: Coord, b: Coord) Coord {
        return .{ .x = b.x - a.x, .y = b.y - a.y };
    }

    fn rotate(c: Coord) Coord {
        return .{ .x = c.y, .y = -1 * c.x };
    }

    fn equal(c1: Coord, c2: Coord) bool {
        return c1.x == c2.x and c1.y == c2.y;
    }
};

var grid: std.ArrayList(Coord) = .empty;

fn treeAt(c: Coord) bool {
    for (grid.items) |p| {
        if (c.equal(p))
            return true;
    }

    return false;
}

fn buildGrid(alloc: std.mem.Allocator) !void {
    var x_ptr: i32 = 0;
    var y_ptr: i32 = 0;

    for (input) |char| {
        switch (char) {
            '#' => {
                const point = Coord{ .x = x_ptr, .y = y_ptr };
                try grid.append(alloc, point);
                x_ptr += 1;
            },
            '\n' => {
                x_ptr = 0;
                y_ptr += 1;
            },

            else => x_ptr += 1,
        }
    }
}

const Square = struct {
    points: [4]Coord,

    pub fn squareHasPoint(s1: Square, p: Coord) bool {
        for (s1.points) |ps| {
            if (ps.equal(p))
                return true;
        }

        return false;
    }

    pub fn squaresEqual(s1: Square, s2: Square) bool {
        for (s1.points) |p| {
            if (!s2.squareHasPoint(p))
                return false;
        }

        return true;
    }
};

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;

    defer grid.deinit(alloc);

    var squares: std.ArrayList(Square) = .empty;
    defer squares.deinit(alloc);

    try buildGrid(alloc);

    for (grid.items, 0..) |p1, i| {
        for (grid.items[i + 1 ..]) |p2| {
            const dist = p1.dist(p2);

            const p3_transform = dist.rotate();
            const p3 = p2.transform(p3_transform);

            const p4_transform = p3_transform.rotate();
            const p4 = p3.transform(p4_transform);

            if (treeAt(p3) and treeAt(p4)) {
                const candidate: Square = .{ .points = [_]Coord{ p1, p2, p3, p4 } };
                var seen_square = false;

                for (squares.items) |seen| {
                    if (candidate.squaresEqual(seen))
                        seen_square = true;
                }

                if (!seen_square)
                    try squares.append(alloc, candidate);
            }
        }
    }

    std.debug.print("Squares: {}\n", .{squares.items.len});
}
