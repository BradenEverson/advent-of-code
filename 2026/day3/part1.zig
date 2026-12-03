const std = @import("std");
const input = @embedFile("data/test2");

// Not gonna be able to code it this morning, but here's my idea for later
//
// Need to find all of the squares created by trees,
//
// For each tree:
// 1. Walk right until you find the next tree at the same y level
// 2. If one exists,
// 2.2. Record distance, check if there is also a tree that distance below both
//      candidate trees
// 3. Repeat for each tree at the same y level to the right of current one
// 4. Do this for every tree
//
// This should.... do it?

var grid: std.ArrayList([]const u8) = .empty;

pub fn get(x: usize, y: usize) bool {
    return grid.items[y][x] == '#';
}

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;

    defer grid.deinit(alloc);
    var squares: u32 = 0;

    var lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| {
        try grid.append(alloc, line);
    }

    for (0..grid.items.len) |y| {
        for (0..grid.items[y].len) |x| {
            const candidate = get(x, y);
            if (candidate) {
                for ((x + 1)..grid.items[y].len) |x_r| {
                    if (get(x_r, y)) {
                        const dist = x_r - x;

                        // Check other two corners
                        if (y + dist < grid.items.len and
                            get(x, y + dist) and
                            get(x_r, y + dist))
                        {
                            squares += 1;
                        }
                    }
                }
            }
        }
    }

    std.debug.print("Squares: {}\n", .{squares});
}
