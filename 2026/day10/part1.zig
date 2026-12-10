const std = @import("std");
const input = @embedFile("data/test");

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
};
const Thing = enum {
    robot,
    empty,
    goal,
    wall,
};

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

    pub fn lowestCost(self: *const Maze, alloc: std.mem.Allocator) !u32 {
        _ = self;
        _ = alloc;

        return 1;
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

    var cost_prod: u32 = 1;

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
