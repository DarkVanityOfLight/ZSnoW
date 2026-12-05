const std = @import("std");

const rain = @import("rain.zig");
const Settings = @import("ParticleSystem.zig").Settings;

const Self = @This();

drops: rain.DropArray,
prng: std.Random.DefaultPrng,
missing_drops: usize,
alloc: std.mem.Allocator,
settings: Settings,

pub fn init(alloc: std.mem.Allocator, io: std.Io, settings: Settings) !Self {
    return .{
        .drops = try rain.DropArray.initCapacity(alloc, settings.n_particles),
        .missing_drops = settings.n_particles,
        .prng = std.Random.DefaultPrng.init(blk: {
            var seed: u64 = undefined;
            io.random(std.mem.asBytes(&seed));
            break :blk seed;
        }),
        .alloc = alloc,
        .settings = settings,
    };
}

pub fn resetDrops(self: *Self) void {
    self.resetDropsTo(self.settings.n_particles);
}

fn resetDropsTo(self: *Self, to: usize) void {
    self.drops.clearRetainingCapacity();
    self.missing_drops = to;
}

pub fn update(self: *Self, width: usize, height: usize, time_delta: u32) void {
    const scaled_delta = @as(f64, @floatFromInt(time_delta)) * self.settings.speed;
    const removed = rain.updateDrops(&self.drops, height, scaled_delta);

    self.missing_drops = rain.spawnNewFlakes(
        self.prng.random(),
        &self.drops,
        self.alloc,
        self.missing_drops + removed,
        width,
        self.settings.scale,
    );
}

pub fn deinit(self: *Self) void {
    self.resetDropsTo(0);
    self.drops.deinit(self.alloc);
}
