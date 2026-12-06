const std = @import("std");
const input = @embedFile("data/input");

var grid: []?usize = undefined;
var grid_length: usize = 0;

pub fn get(x: usize, y: usize) *?usize {
    const loc = y * grid_length + x;
    return &grid[loc];
}

pub fn find(val: usize) struct { usize, usize } {
    for (0..grid_length) |x| {
        for (0..grid_length) |y| {
            if (get(x, y).*.? == val)
                return .{ x, y };
        }
    }

    return .{ 0, 0 };
}

var constraint_scratch: [4]usize = undefined;

pub fn constraints(x: usize, y: usize) []usize {
    var ptr: usize = 0;

    if (x > 0) {
        if (get(x - 1, y).*) |v| {
            constraint_scratch[ptr] = v;
            ptr += 1;
        }
    }

    if (y > 0) {
        if (get(x, y - 1).*) |v| {
            constraint_scratch[ptr] = v;
            ptr += 1;
        }
    }

    if (x < grid_length - 1) {
        if (get(x + 1, y).*) |v| {
            constraint_scratch[ptr] = v;
            ptr += 1;
        }
    }

    if (y < grid_length - 1) {
        if (get(x, y + 1).*) |v| {
            constraint_scratch[ptr] = v;
            ptr += 1;
        }
    }

    return constraint_scratch[0..ptr];
}

var vertices: std.AutoHashMapUnmanaged(
    usize,
    std.AutoHashMapUnmanaged(usize, void),
) =
    .empty;

pub fn findCorner() usize {
    var verts = vertices.iterator();
    while (verts.next()) |vert| {
        if (vert.value_ptr.size == 2) {
            return vert.key_ptr.*;
        }
    }

    return 0;
}

pub fn fitsConstrains(con: []usize, corner: bool, frame: bool) usize {
    var verts = vertices.iterator();
    while (verts.next()) |vert| {
        var good = true;
        for (con) |c| {
            good &= vert.value_ptr.contains(c);
        }

        if (corner) {
            good &= vert.value_ptr.size == 2;
        } else {
            good &= vert.value_ptr.size > 2;
        }

        if (frame) {
            good &= vert.value_ptr.size <= 3;
        }

        if (good) {
            return vert.key_ptr.*;
        }
    }

    return 0;
}

pub fn remove(alloc: std.mem.Allocator, id: usize) void {
    const entry = vertices.getPtr(id).?;
    entry.deinit(alloc);

    _ = vertices.remove(id);
}

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;

    defer {
        var vals = vertices.valueIterator();

        while (vals.next()) |val|
            val.deinit(alloc);

        vertices.deinit(alloc);
    }

    var lines = std.mem.tokenizeAny(u8, input, "\n");

    // Initialize all vertices first :)
    while (lines.next()) |line| {
        var split = std.mem.tokenizeAny(u8, line, "-,");
        const id = split.next().?;

        const light: usize = try std.fmt
            .parseInt(usize, id, 10);

        try vertices.put(alloc, light, .empty);

        while (split.next()) |connection| {
            const conn: usize = try std.fmt
                .parseInt(usize, connection, 10);

            try vertices.put(alloc, conn, .empty);
        }
    }

    // Now do it all again but track ALL connections
    lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| {
        var split = std.mem.tokenizeAny(u8, line, "-,");
        const id = split.next().?;

        const light: usize = try std.fmt
            .parseInt(usize, id, 10);

        while (split.next()) |connection| {
            const conn: usize = try std.fmt
                .parseInt(usize, connection, 10);

            try vertices.getPtr(light).?.put(alloc, conn, {});
            try vertices.getPtr(conn).?.put(alloc, light, {});
        }
    }

    // Create the grid, place a corner
    grid = try alloc.alloc(?usize, vertices.size);
    grid_length = std.math.sqrt(vertices.size);

    // var entries = vertices.iterator();
    // while (entries.next()) |entry| {
    //     std.debug.print("{}-", .{entry.key_ptr.*});
    //     var connections = entry.value_ptr.keyIterator();
    //     while (connections.next()) |conn|
    //         std.debug.print("{},", .{conn.*});
    //
    //     std.debug.print("\n", .{});
    // }

    for (grid) |*g| g.* = null;
    defer alloc.free(grid);

    const first_corner = findCorner();

    get(0, 0).* = first_corner;
    remove(alloc, first_corner);

    var x: usize = 1;
    var y: usize = 0;

    var level: usize = 0;

    var curr_dir: enum { right, down, left, up } = .right;

    // get(47, 30).* = 1;
    // remove(alloc, 1);
    //
    // get(29, 59).* = 2;
    // remove(alloc, 2);
    //
    // get(56, 35).* = 3;
    // remove(alloc, 3);

    while (vertices.size > 0) {
        const cons = constraints(x, y);

        const is_corner =
            ((x == grid_length - 1) or (x == 0)) and
            ((y == grid_length - 1) or (y == 0));

        const fit = fitsConstrains(cons, is_corner, level == 0);

        get(x, y).* = fit;
        remove(alloc, fit);

        if (x == grid_length - 1 - level and curr_dir == .right) {
            curr_dir = .down;
        } else if (y == grid_length - 1 - level and curr_dir == .down) {
            curr_dir = .left;
        } else if (x == level and curr_dir == .left) {
            curr_dir = .up;
        } else if (y == 1 + level and curr_dir == .up) {
            curr_dir = .right;
            level += 1;
        }

        switch (curr_dir) {
            .right => x += 1,
            .left => x -= 1,
            .down => y += 1,
            .up => y -= 1,
        }
    }

    const loc_2026 = find(2026);
    const moved = .{ loc_2026.@"0" + 20, loc_2026.@"1" + 26 };

    std.debug.print("{any}\n", .{moved});
}
