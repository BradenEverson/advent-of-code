const std = @import("std");
const input = @embedFile("data/input");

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

    pub fn go(a: Coord, dir: Direction) Coord {
        return switch (dir) {
            .left => a.left(),
            .right => a.right(),
            .down => a.down(),
            .up => a.up(),
        };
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

const MAX_ROBOTS: usize = 16;

const State = struct {
    robots: [MAX_ROBOTS]Coord,

    len: usize = 0,
};

const Direction = enum {
    up,
    down,
    left,
    right,
};

const Candidate = struct {
    g: usize,
    h: usize,
    state: State,

    pub fn next(
        curr: Candidate,
        grid: *const Maze,
        dir: Direction,
    ) Candidate {
        var new_curr = Candidate{
            .g = curr.g + 1,
            .h = 0,
            .state = .{
                .robots = @splat(.{ .x = 0, .y = 0 }),
                .len = curr.state.len,
            },
        };

        for (curr.state.robots[0..curr.state.len], 0..) |coord, i| {
            const candidate = coord.go(dir);

            const thing_at = grid.get(candidate.x, candidate.y);
            if (thing_at == .empty or thing_at == .goal or thing_at == .robot) {
                new_curr.state.robots[i] = candidate;
                new_curr.h = @max(new_curr.h, candidate.dist(grid.robot_goal_pairs.items[i].g));
            } else {
                new_curr.state.robots[i] = coord;
                new_curr.h = @max(new_curr.h, coord.dist(grid.robot_goal_pairs.items[i].g));
            }
        }

        return new_curr;
    }
};

pub fn ordCandidate(_: void, a: Candidate, b: Candidate) std.math.Order {
    return switch (std.math.order(a.g + a.h, b.g + b.h)) {
        .eq => std.math.order(a.h, b.h),
        else => |ord| ord,
    };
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

        var start_candidate = Candidate{
            .g = 0,
            .h = 0,
            .state = .{
                .robots = @splat(.{ .x = 0, .y = 0 }),
                .len = 0,
            },
        };

        for (self.robot_goal_pairs.items, 0..) |rpg, i| {
            start_candidate.state.robots[i] = rpg.r;
            start_candidate.h = @max(start_candidate.h, rpg.r.dist(rpg.g));
            start_candidate.state.len += 1;
        }

        try open_set.push(alloc, start_candidate);

        var closed_set: std.AutoArrayHashMapUnmanaged(State, void) = .empty;
        defer closed_set.deinit(alloc);

        while (open_set.pop()) |candidate| {
            if (closed_set.contains(candidate.state)) {
                continue;
            }
            const directions = [4]Direction{ .up, .down, .left, .right };
            for (directions) |dir| {
                const new_state = candidate.next(self, dir);
                if (!closed_set.contains(new_state.state)) {
                    if (new_state.h == 0) {
                        return new_state.g;
                    }

                    try open_set.push(alloc, new_state);
                }
            }

            try closed_set.put(alloc, candidate.state, {});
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
