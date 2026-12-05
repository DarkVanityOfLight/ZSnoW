const std = @import("std");
const SnowSystem = @import("SnowSystem.zig");
const RainSystem = @import("RainSystem.zig");

const Config = @import("Config.zig");

const snow = @import("snow.zig");
const rain = @import("rain.zig");

pub const Settings = struct {
    speed: f32 = 1.0,
    n_particles: usize = 200,
    scale: usize = 1,
    color: u32 = 0xFFFFFF,
};

pub const ParticleSystem = union(enum) {
    snow_system: SnowSystem,
    rain_system: RainSystem,

    pub fn init(t: Config.ParticleType, settings: Settings, alloc: std.mem.Allocator, io: std.Io) !ParticleSystem {
        return switch (t) {
            .snow => .{ .snow_system = try SnowSystem.init(alloc, io, settings) },
            .rain => .{ .rain_system = try RainSystem.init(alloc, io, settings) },
        };
    }

    pub fn update(self: *ParticleSystem, width: usize, height: usize, dt: u32) void {
        switch (self.*) {
            inline else => |*system| system.update(width, height, dt),
        }
    }

    pub fn render(self: *ParticleSystem, buffer: []u32, width: usize, scale: usize) !void {
        switch (self.*) {
            .snow_system => |*snow_system| {
                try snow.renderFlakes(
                    &snow_system.flakes,
                    buffer,
                    width * scale,
                    scale,
                    snow_system.settings.color,
                );
            },
            .rain_system => |*rain_system| {
                try rain.renderDrops(
                    &rain_system.drops,
                    buffer,
                    width * scale,
                    scale,
                    rain_system.settings.color,
                );
            },
        }
    }

    pub fn resetParticles(self: *ParticleSystem) void {
        switch (self.*) {
            .snow_system => |*snow_system| snow_system.resetFlakes(),
            .rain_system => |*rain_system| rain_system.resetDrops(),
        }
    }

    pub fn deinit(self: *ParticleSystem) void {
        switch (self.*) {
            inline else => |*system| system.deinit(),
        }
    }
};
