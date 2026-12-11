const std = @import("std");
const input = @embedFile("data/input");

// If i'm thinking of this correctly, this could be pretty easy
//
// Every time there is an if check, we can split into two different
// "timelines" and we just need to work backwards and count how many
// of these there are... I think?

pub const Instruction = union(enum) {
    expr: Expression,
    cond: Conditional,

    pub fn apply(instr: Instruction, to: i64) i64 {
        switch (instr) {
            .cond => |cond| if (cond.isTrue(to)) {
                return cond.expr_if_true.apply(to);
            } else {
                return to;
            },

            .expr => |expr| return expr.apply(to),
        }
    }
};

pub const Conditional = struct {
    cond: enum { greater, less },
    than: i64,
    expr_if_true: Expression,

    pub fn isTrue(cond: Conditional, to: i64) bool {
        return switch (cond.cond) {
            .greater => to > cond.than,
            .less => to < cond.than,
        };
    }
};

pub const Expression = union(enum) {
    val_plus_acc: i64,
    acc_plus_val: i64,
    val_minus_acc: i64,
    acc_minus_val: i64,

    pub fn apply(expr: Expression, acc: i64) i64 {
        return switch (expr) {
            .val_plus_acc => |val| val + acc,
            .val_minus_acc => |val| val - acc,
            .acc_plus_val => |val| acc + val,
            .acc_minus_val => |val| acc - val,
        };
    }
};

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;

    var instructions: std.ArrayList(Instruction) = .empty;
    defer instructions.deinit(alloc);

    var lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| {
        var if_split = std.mem.tokenizeSequence(u8, line[6..], " if ");
        const expr = if_split.next().?;

        var expr_parts = std.mem.tokenizeAny(u8, expr, " ");
        const first = expr_parts.next().?;
        const operation = expr_parts.next().?;
        const second = expr_parts.next().?;

        var instr: Instruction = undefined;

        if (std.mem.eql(u8, "acc", first)) {
            const number = std.fmt.parseInt(i64, second, 10) catch unreachable;
            instr = if (operation[0] == '+') .{ .expr = .{ .acc_plus_val = number } } else .{ .expr = .{ .acc_minus_val = number } };
        } else {
            const number = std.fmt.parseInt(i64, first, 10) catch unreachable;
            instr = if (operation[0] == '+') .{ .expr = .{ .val_plus_acc = number } } else .{ .expr = .{ .val_minus_acc = number } };
        }

        if (if_split.next()) |if_stmnt| {
            const check = if_stmnt[4..];
            var parts = std.mem.tokenizeAny(u8, check, " ");
            const gt_lt = parts.next().?;
            const val = parts.next().?;
            const val_i64 = std.fmt.parseInt(i64, val, 10) catch unreachable;

            if (gt_lt[0] == '>') {
                const e = instr.expr;
                instr = .{ .cond = .{ .cond = .greater, .than = val_i64, .expr_if_true = e } };
            } else {
                const e = instr.expr;
                instr = .{ .cond = .{ .cond = .less, .than = val_i64, .expr_if_true = e } };
            }
        }

        try instructions.append(alloc, instr);

        std.debug.print("{any}\n", .{instr});
    }

    var acc: i64 = 2026;

    for (instructions.items) |instr| {
        acc = instr.apply(acc);
    }

    std.debug.print("Final Acc: {}\n", .{acc});
}
