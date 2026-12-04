const std = @import("std");
const input = @embedFile("data/input");

// Okay so I think I'm cooking with this idea
//
// Take all of the necessary positions in the
// large barcode, so like R:0, ?:1, G:2
//
// Create a scratchpad of the same size
//
// Iterate from len=1..len(barcode)
// Walk the barcode, placing each constraint
// in the scratchpad as it's value mod len
// If there's ever a collision that isn't the
// same color or a ?, continue to next size

pub fn matchsOrOpen(check: u8, on: u8) bool {
    return check == on or on == '?' or check == '?';
}

pub fn minLengthBarcodeMatch(barcode: []const u8, scratchpad: []u8) usize {
    outer: for (1..barcode.len + 1) |len| {
        for (scratchpad) |*val| {
            val.* = '?';
        }

        for (barcode, 0..) |char, i| {
            const pos = @mod(i, len);
            if (matchsOrOpen(char, scratchpad[pos])) {
                if (char != '?')
                    scratchpad[pos] = char;
            } else {
                continue :outer;
            }
        }

        return len;
    }
    return barcode.len;
}

pub fn main(init: std.process.Init) !void {
    const alloc = init.gpa;

    var big_barcode: std.ArrayList(u8) = .empty;
    defer big_barcode.deinit(alloc);

    var lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| {
        try big_barcode.appendSlice(alloc, line);
    }

    const scratchpad = try alloc.alloc(u8, big_barcode.items.len);
    defer alloc.free(scratchpad);

    const min_len = minLengthBarcodeMatch(big_barcode.items, scratchpad);

    std.debug.print("Min length on BIG BARCODE: {}\n", .{min_len});
}
