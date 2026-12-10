const std = @import("std");
const input = @embedFile("data/test");

// I think that A* can still do the job??? h could be the sum of all
// manhattan distances perhaps.
//
// Then the seen set is now a hashet of a list of all the Coords of multiple robots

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
    gs: []usize,
    hs: []usize,
    coords: []Coord,

    pub fn deinit(self: *Candidate, alloc: std.mem.Allocator) void {
        alloc.free(self.gs);
        alloc.free(self.hs);
        alloc.free(self.coords);
    }
};

pub fn ordCandidate(_: void, a: Candidate, b: Candidate) std.math.Order {
    var a_score: usize = 0;
    var b_score: usize = 0;

    for (a.hs) |h|
        a_score += h;
    for (a.gs) |g|
        a_score += g;

    for (b.hs) |h|
        b_score += h;
    for (b.gs) |g|
        b_score += g;

    return std.math.order(a_score, b_score);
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

    pub fn shortestCostBroadcastPath(self: *const Maze, alloc: std.mem.Allocator) !usize {
        var open_set: std.PriorityQueue(Candidate, void, ordCandidate) = .empty;
        defer open_set.deinit(alloc);

        const start_pos = try alloc.alloc(Coord, self.robot_goal_pairs.items.len);
        defer alloc.free(start_pos);
        for (start_pos, 0..) |*p, i|
            p.* = self.robot_goal_pairs.items[i].g;

        const gs = try alloc.alloc(usize, self.robot_goal_pairs.items.len);
        defer alloc.free(gs);
        for (gs) |*g|
            g.* = 0;

        const hs = try alloc.alloc(usize, self.robot_goal_pairs.items.len);
        defer alloc.free(hs);
        for (hs, 0..) |*h, i|
            h.* = self.robot_goal_pairs.items[i].r.dist(self.robot_goal_pairs.items[i].g);

        try open_set.push(alloc, .{ .coords = start_pos, .gs = gs, .hs = hs });

        var closed_set: std.AutoArrayHashMapUnmanaged(Coord, void) = .empty;
        defer closed_set.deinit(alloc);

        while (open_set.pop()) |candidate| {
            std.debug.print("{any}\n", .{candidate});
            // TODO: Try all 4 directions
        }

        return 0;
    }

    pub fn lowestCost(self: *const Maze, alloc: std.mem.Allocator) !usize {
        return self.shortestCostBroadcastPath(alloc);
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
