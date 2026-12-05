const std = @import("std");

pub const Coordinates = struct { x: usize, y: usize };

// zig fmt: off
pub const FlakePattern = struct {
    x_size: usize,
    y_size: usize,
    pattern: []const []const bool,
    max_scale: ?usize, // Should this pattern be scaled and if yes how much
};



pub const flake0 = FlakePattern{ .pattern = &[_][]const bool{
    &[_]bool{ true, false, true },
    &[_]bool{ false, true, false },
    &[_]bool{ true, false, true },
}, .y_size = 3, .x_size = 3, .max_scale = 3 };

pub const flake1 = FlakePattern{ .pattern = &[_][]const bool{
    &[_]bool{ false, true, false, false, false, true, false, false },
    &[_]bool{ true, true, false, true, false, true, true, false },
    &[_]bool{ false, false, true, false, true, false, false, false },
    &[_]bool{ false, true, false, true, false, true, false, false },
    &[_]bool{ false, false, true, false, true, false, false, false },
    &[_]bool{ true, true, false, true, false, true, true, false },
    &[_]bool{ false, true, false, false, false, true, false, false },
    &[_]bool{ false, false, false, false, false, false, false, false },
}, .y_size = 8, .x_size = 8, .max_scale = 1 };

pub const flake2 = FlakePattern{ .pattern = &[_][]const bool{
    &[_]bool{ true, true, false, false, false, false, false, false, false, false, false, false, false, true, true, false },
    &[_]bool{ false, true, true, false, false, false, false, false, false, false, false, false, true, true, false, false },
    &[_]bool{ false, false, true, true, false, false, false, false, false, false, false, true, true, false, false, false },
    &[_]bool{ false, false, false, true, true, false, false, false, false, false, true, true, false, false, false, false },
    &[_]bool{ false, false, false, false, true, true, false, false, false, true, true, false, false, false, false, false },
    &[_]bool{ false, false, false, false, false, true, true, false, true, true, false, false, false, false, false, false },
    &[_]bool{ false, false, false, false, false, false, true, true, true, false, false, false, false, false, false, false },
    &[_]bool{ false, false, false, false, false, true, true, false, true, true, false, false, false, false, false, false },
    &[_]bool{ false, false, false, false, true, true, false, false, false, true, true, false, false, false, false, false },
    &[_]bool{ false, false, false, true, true, false, false, false, false, false, true, true, false, false, false, false },
    &[_]bool{ false, false, true, true, false, false, false, false, false, false, false, true, true, false, false, false },
    &[_]bool{ false, true, true, false, false, false, false, false, false, false, false, false, true, true, false, false },
    &[_]bool{ true, true, false, false, false, false, false, false, false, false, false, false, false, true, true, false },
}, .y_size = 13, .x_size = 16, .max_scale = 1 };

pub const flake3 = FlakePattern{ .pattern = &[_][]const bool{
    &[_]bool{ false, false, true, false, true, false, false, false },
    &[_]bool{ false, false, false, true, false, false, false, false },
    &[_]bool{ true, false, false, true, false, false, true, false },
    &[_]bool{ false, true, true, false, true, true, false, false },
    &[_]bool{ true, false, false, true, false, false, true, false },
    &[_]bool{ false, false, false, true, false, false, false, false },
    &[_]bool{ false, false, true, false, true, false, false, false },
    &[_]bool{ false, false, false, false, false, false, false, false },
}, .y_size = 8, .x_size = 8, .max_scale = 1 };

pub const flake4 =
    FlakePattern{ .pattern = &[_][]const bool{
    &[_]bool{ false, true, false, false, false, true, false, false },
    &[_]bool{ true, true, false, true, false, true, true, false },
    &[_]bool{ false, false, true, false, true, false, false, false },
    &[_]bool{ false, true, false, true, false, true, false, false },
    &[_]bool{ false, false, true, false, true, false, false, false },
    &[_]bool{ true, true, false, true, false, true, true, false },
    &[_]bool{ false, true, false, false, false, true, false, false },
    &[_]bool{ false, false, false, false, false, false, false, false },
}, .y_size = 8, .x_size = 8, .max_scale = 1 };

pub const flake5 =
    FlakePattern{ .pattern = &[_][]const bool{
    &[_]bool{ false, false, true, false, true, false, false, false },
    &[_]bool{ false, false, false, true, false, false, false, false },
    &[_]bool{ true, false, false, true, false, false, true, false },
    &[_]bool{ false, true, true, false, true, true, false, false },
    &[_]bool{ true, false, false, true, false, false, true, false },
    &[_]bool{ false, false, false, true, false, false, false, false },
    &[_]bool{ false, false, true, false, true, false, false, false },
    &[_]bool{ false, false, false, false, false, false, false, false },
}, .y_size = 8, .x_size = 8, .max_scale = 1 };

pub const flake6 = FlakePattern{ .pattern = &[_][]const bool{
    &[_]bool{ true, false, true },
    &[_]bool{ false, true, false },
    &[_]bool{ true, false, true },
}, .y_size = 3, .x_size = 3, .max_scale = 2 };

// ============= Minecraft Flakes =============
pub const mc_flake0 = FlakePattern{
    .pattern = &[_][]const bool{
        &[_]bool{ false, true,  false},
        &[_]bool{ true,  false, true },
        &[_]bool{ false, true,  false }
    }, .y_size = 3, .x_size = 3, .max_scale = 3
};


pub const mc_flake1 = FlakePattern{
    .pattern = &[_][]const bool{
        &[_]bool{ false, true, false },
        &[_]bool{ true, true, true },
        &[_]bool{ false, true, false}
    }, .y_size = 3, .x_size = 3, .max_scale = 3
};

pub const mc_flake2 = FlakePattern{
    .pattern = &[_][]const bool{
        &[_]bool{true},
    }, .y_size = 1, .x_size = 1, .max_scale = 4
};

// zig fmt: on
pub const Flake = struct {
    pattern: *const FlakePattern,
    x: f64,
    y: f64,
    z: u8,
    dy: f64,
    dx: f64,
    scale: usize,
    arena: std.heap.ArenaAllocator,

    pub fn init(
        pattern: *const FlakePattern,
        x: f32,
        y: f32,
        z: u8,
        dy: f64,
        dx: f64,
        scale: ?usize,
        alloc: std.mem.Allocator,
    ) !Flake {
        var arena = std.heap.ArenaAllocator.init(alloc);
        errdefer arena.deinit();
        const arena_alloc = arena.allocator();
        const scaled_pattern = try arena_alloc.create(FlakePattern);
        if ((scale orelse 0) > 1) {
            scaled_pattern.* = try scalePattern(
                pattern.*,
                scale.?,
                scale.?,
                arena_alloc,
            );
        } else {
            scaled_pattern.* = pattern.*;
        }

        return Flake{
            .pattern = scaled_pattern,
            .x = x,
            .y = y,
            .z = z,
            .dy = dy,
            .dx = dx,
            .scale = (scale orelse 1),
            .arena = arena,
        };
    }

    // dx, dy to move
    // FIXME: Check that we don't overflow
    pub fn move(flake: *Flake, dx: f64, dy: f64) void {
        flake.x = flake.x + dx;
        flake.y = flake.y + dy;
    }

    // Obtain the top left corner considering screen scaling
    pub fn normalizeCoordinates(flake: *const Flake, screen_scale: usize) Coordinates {
        const x: usize = @intFromFloat(flake.x);
        const y: usize = @intFromFloat(flake.y);
        return Coordinates{ .x = x * screen_scale, .y = y * screen_scale };
    }

    pub fn normalizeX(flake: *const Flake) usize {
        return @intFromFloat(flake.x);
    }

    pub fn normalizeY(flake: *const Flake) usize {
        return @intFromFloat(flake.y);
    }

    pub fn deinit(flake: *const Flake) void {
        flake.arena.deinit();
    }
};

// pub const flake_patterns = [_]*const FlakePattern{ &flake0, &flake1, &flake3, &flake4, &flake5, &flake6 };
// pub const flake_patterns = [_]*const FlakePattern{ &mc_flake0, &mc_flake1, &mc_flake2, &mc_flake3 };

pub const flake_patterns = [_]*const FlakePattern{ &mc_flake0, &mc_flake1, &mc_flake2, &flake0, &flake1, &flake3, &flake4, &flake5, &flake6 };

// TODO implement a xpm parser
// TODO Scale flakes

pub fn scalePattern(flake_pattern: FlakePattern, scale_x: usize, scale_y: usize, alloc: std.mem.Allocator) !FlakePattern {
    const x_size = flake_pattern.x_size * scale_x;
    const y_size = flake_pattern.y_size * scale_y;

    // Allocate the new pattern (y_size x x_size)
    const new_pattern = try alloc.alloc([]bool, y_size);
    errdefer alloc.free(new_pattern);
    var initialized: usize = 0;
    errdefer for (new_pattern[0..initialized]) |row| alloc.free(row);
    for (0..y_size) |i| {
        new_pattern[i] = try alloc.alloc(bool, x_size);
        initialized += 1;
    }

    // Fill the new pattern with scaled values
    for (0..y_size) |row| {
        for (0..x_size) |column| {
            // Find the corresponding source coordinates
            const src_y = (row * flake_pattern.y_size) / y_size;
            const src_x = (column * flake_pattern.x_size) / x_size;

            // Set the pixel in the new pattern to match the original
            new_pattern[row][column] = flake_pattern.pattern[src_y][src_x];
        }
    }

    // Return the scaled pattern
    return FlakePattern{
        .y_size = @intCast(y_size),
        .x_size = @intCast(x_size),
        .pattern = new_pattern,
        .max_scale = null, // indicate this shouldn't be scaled further
    };
}

pub fn printPattern(flake: FlakePattern) void {
    for (flake.pattern) |row| {
        for (row) |value| {
            std.debug.print("{}", .{@intFromBool(value)});
        }
        std.debug.print("\n", .{});
    }
}

test "test scaling" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    const allocator = arena.allocator();
    const scaled_pattern = try scalePattern(flake0, 2, 2, allocator);
    defer arena.deinit();
    try std.testing.expectEqual(@as(u16, 6), scaled_pattern.x_size);
    try std.testing.expectEqual(@as(u16, 6), scaled_pattern.y_size);
    for (scaled_pattern.pattern, 0..) |row, y| {
        for (row, 0..) |pixel, x| {
            try std.testing.expectEqual(flake0.pattern[y / 2][x / 2], pixel);
        }
    }
}

fn checkScalingAllocations(alloc: std.mem.Allocator) !void {
    const pattern = try scalePattern(flake0, 3, 2, alloc);
    defer alloc.free(pattern.pattern);
    defer for (pattern.pattern) |row| alloc.free(row);
    try std.testing.expectEqual(@as(u16, 9), pattern.x_size);
    try std.testing.expectEqual(@as(u16, 6), pattern.y_size);
}

test "scaling cleans up partial allocations" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, checkScalingAllocations, .{});
}

fn checkFlakeAllocations(alloc: std.mem.Allocator) !void {
    const flake = try Flake.init(&flake0, 0, 0, 0, 0.1, 0, 3, alloc);
    defer flake.deinit();
}

test "flake initialization cleans up allocation failures" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, checkFlakeAllocations, .{});
}
