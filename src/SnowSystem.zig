const snow = @import("snow.zig");
const std = @import("std");
const Settings = @import("ParticleSystem.zig").Settings;

const Self = @This();

flakes: snow.FlakeArray,
prng: std.Random.DefaultPrng,
missing_flakes: usize,
alloc: std.mem.Allocator,
settings: Settings,

pub fn init(alloc: std.mem.Allocator, io: std.Io, settings: Settings) !Self {
    return .{
        .flakes = try snow.FlakeArray.initCapacity(alloc, settings.n_particles),
        .missing_flakes = settings.n_particles,
        .prng = std.Random.DefaultPrng.init(blk: {
            var seed: u64 = undefined;
            io.random(std.mem.asBytes(&seed));
            break :blk seed;
        }),
        .alloc = alloc,
        .settings = settings,
    };
}

pub fn resetFlakes(self: *Self) void {
    self.resetFlakesTo(self.settings.n_particles);
}

fn resetFlakesTo(self: *Self, to: usize) void {
    for (self.flakes.items) |flake| {
        flake.deinit();
    }

    self.flakes.clearRetainingCapacity();
    self.missing_flakes = to;
}

pub fn update(self: *Self, width: usize, height: usize, time_delta: u32) void {
    const scaled_delta = @as(f64, @floatFromInt(time_delta)) * self.settings.speed;
    const removed: usize = snow.updateFlakes(
        &self.flakes,
        height,
        width,
        scaled_delta,
    );
    self.missing_flakes = snow.spawnNewFlakes(
        self.prng.random(),
        &self.flakes,
        self.alloc,
        self.missing_flakes + removed,
        width,
        self.settings.scale,
        time_delta,
    );
}

pub fn deinit(self: *Self) void {
    self.resetFlakesTo(0);
    self.flakes.deinit(self.alloc);
}

// Tests
fn checkParticleLifecycle(alloc: std.mem.Allocator) !void {
    var system = Self{
        .flakes = try snow.FlakeArray.initCapacity(alloc, 2),
        .prng = std.Random.DefaultPrng.init(42),
        .missing_flakes = 0,
        .settings = .{},
        .alloc = alloc,
    };
    defer system.deinit();
    for (0..2) |_| {
        const flake = try snow.generateRandomFlake(system.prng.random(), 1920, 1, alloc);
        system.flakes.appendAssumeCapacity(flake);
    }
    system.resetFlakesTo(10);
    try std.testing.expectEqual(@as(usize, 0), system.flakes.items.len);
    try std.testing.expectEqual(@as(usize, 10), system.missing_flakes);
    const flake = try snow.generateRandomFlake(system.prng.random(), 1920, 1, alloc);
    system.flakes.appendAssumeCapacity(flake);
    // Expiration must free both the particle and its pattern allocations.
    const removed = snow.updateFlakes(&system.flakes, 1, 1920, 1000);
    try std.testing.expectEqual(@as(usize, 1), removed);
    try std.testing.expectEqual(@as(usize, 0), system.flakes.items.len);
}

test "particle lifecycle cleans up on success and allocation failure" {
    try std.testing.checkAllAllocationFailures(std.testing.allocator, checkParticleLifecycle, .{});
}
