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
};

// pub const flake_patterns = [_]*const FlakePattern{ &flake0, &flake1, &flake3, &flake4, &flake5, &flake6 };
// pub const flake_patterns = [_]*const FlakePattern{ &mc_flake0, &mc_flake1, &mc_flake2, &mc_flake3 };

pub const flake_patterns = [_]*const FlakePattern{ &mc_flake0, &mc_flake1, &mc_flake2, &flake0, &flake1, &flake3, &flake4, &flake5, &flake6 };

// TODO implement a xpm parser
// TODO Scale flakes

pub fn printPattern(flake: FlakePattern) void {
    for (flake.pattern) |row| {
        for (row) |value| {
            std.debug.print("{}", .{@intFromBool(value)});
        }
        std.debug.print("\n", .{});
    }
}
