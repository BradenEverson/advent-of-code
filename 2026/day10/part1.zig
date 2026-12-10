const std = @import("std");
const input = @embedFile("data/input");

// This one, at least how it sounds, should really just be A* (if possible since there's technically
// many different goals in a grid)
//
// Could also segment out the mazes by walls that are entirely * then A* would be all good, we'll  see

const Coord = struct {
    x: usize,
    y: usize,
    pub fn dist(a: Coord, b: Coord) usize {
        const x = if (a.x > b.x) a.x - b.x else b.x - a.x;
        const y = if (a.y > b.y) a.y - b.y else b.y - a.y;

        return x + y;
    }

    pub fn up(a: Coord) Coord {
        return .{ .x = a.x, .y = a.y - 1 };
    }
    pub fn down(a: Coord) Coord {
        return .{ .x = a.x, .y = a.y + 1 };
    }
    pub fn left(a: Coord) Coord {
        return .{ .x = a.x - 1, .y = a.y };
    }
    pub fn right(a: Coord) Coord {
        return .{ .x = a.x + 1, .y = a.y };
    }
};
const Thing = enum {
    robot,
    empty,
    goal,
    wall,
};

const Candidate = struct {
    g: usize,
    h: usize,
    coord: Coord,
};

pub fn ordCandidate(_: void, a: Candidate, b: Candidate) std.math.Order {
    return std.math.order(a.g + a.h, b.g + b.h);
}

const Maze = struct {
    grid: std.ArrayList([]const u8) = .empty,
    robot_goal_pairs: std.ArrayList(struct { r: Coord, g: Coord }) = .empty,

    pub fn get(self: *const Maze, x: usize, y: usize) Thing {
        return switch (self.grid.items[y][x]) {
            '@' => .robot,
            '.' => .empty,
            'S' => .goal,
            else => .wall,
        };
    }

    pub fn findRobotGoals(self: *Maze, alloc: std.mem.Allocator) !void {
        var robots: std.ArrayList(Coord) = .empty;
        defer robots.deinit(alloc);

        var goals: std.ArrayList(Coord) = .empty;
        defer goals.deinit(alloc);

        for (0..self.grid.items.len) |y| {
            for (0..self.grid.items[y].len) |x| {
                switch (self.get(x, y)) {
                    .robot => try robots.append(alloc, .{ .x = x, .y = y }),
                    .goal => try goals.append(alloc, .{ .x = x, .y = y }),
                    else => {},
                }
            }
        }

        // A robot's goal is the closest goal to them that is not
        // behind them horizontally
        for (0..robots.items.len) |i| {
            try self.robot_goal_pairs.append(alloc, .{
                .r = robots.items[i],
                .g = goals.items[i],
            });
        }
    }

    pub fn shortestCostPathTo(self: *const Maze, alloc: std.mem.Allocator, start: Coord, end: Coord) !usize {
        var open_set: std.PriorityQueue(Candidate, void, ordCandidate) = .empty;
        defer open_set.deinit(alloc);

        try open_set.push(alloc, .{ .coord = start, .g = 0, .h = start.dist(end) });

        var closed_set: std.AutoArrayHashMapUnmanaged(Coord, void) = .empty;
        defer closed_set.deinit(alloc);

        while (open_set.pop()) |candidate| {
            const checks = [4]Coord{
                candidate.coord.up(),
                candidate.coord.down(),
                candidate.coord.left(),
                candidate.coord.right(),
            };

            for (checks) |check| {
                if (check.dist(end) == 0) {
                    return candidate.g + 1;
                }

                if (self.get(check.x, check.y) == .empty and !closed_set.contains(check)) {
                    try open_set.push(alloc, .{
                        .coord = check,
                        .h = check.dist(end),
                        .g = candidate.g + 1,
                    });
                }
            }

            try closed_set.put(alloc, candidate.coord, {});
        }

        return 0;
    }

    pub fn lowestCost(self: *const Maze, alloc: std.mem.Allocator) !usize {
        var cost: usize = 0;

        for (self.robot_goal_pairs.items) |rgp|
            cost += try self.shortestCostPathTo(alloc, rgp.r, rgp.g);

        return cost;
    }

    pub fn deinit(self: *Maze, alloc: std.mem.Allocator) void {
        self.grid.deinit(alloc);
        self.robot_goal_pairs.deinit(alloc);
    }
};

var mazes: std.ArrayList(Maze) = .empty;

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;

    defer {
        for (mazes.items) |*maze|
            maze.deinit(alloc);

        mazes.deinit(alloc);
    }

    var lines = std.mem.tokenizeAny(u8, input, "\n");
    var working_maze = Maze{};

    while (lines.next()) |line| {
        if (line.len == 1) {
            try working_maze.findRobotGoals(alloc);
            try mazes.append(alloc, working_maze);
            working_maze = .{};
        } else {
            try working_maze.grid.append(alloc, line);
        }
    }

    try working_maze.findRobotGoals(alloc);
    try mazes.append(alloc, working_maze);
    working_maze = .{};

    var cost_prod: usize = 1;

    for (mazes.items) |maze| {
        // for (maze.robot_goal_pairs.items) |rgp|
        //     std.debug.print("{any}\n", .{rgp});
        //
        // std.debug.print("---------\n", .{});

        const cost = try maze.lowestCost(alloc);
        std.debug.print("{}\n", .{cost});
        cost_prod *= cost;
    }

    std.debug.print("Cost Product: {}\n", .{cost_prod});
}
