const std = @import("std");
const input = @embedFile("data/input");

// Not gonna be able to code it this morning, but here's my idea for later
//
// Need to find all of the squares created by trees,
// first collect each tree location as a coordinate.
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

pub fn main() !void {}
