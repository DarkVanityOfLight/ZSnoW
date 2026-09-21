const std = @import("std");
const SnowSystem = @import("SnowSystem.zig");
const RainSystem = @import("RainSystem.zig");

const Config = @import("Config.zig");

const snow = @import("snow.zig");
const rain = @import("rain.zig");

pub const Settings = struct {
    speed: f32 = 1.0,
    nParticles: usize = 200,
    scale: usize = 1,
    color: u32 = 0xFFFFFF,
};

pub const ParticleSystem = union(enum) {
    snowSystem: SnowSystem,
    rainSystem: RainSystem,

    pub fn init(t: Config.ParticleType, settings: Settings, alloc: std.mem.Allocator, io: std.Io) !ParticleSystem {
        return switch (t) {
            .snow => .{ .snowSystem = try SnowSystem.init(alloc, io, settings) },
            .rain => .{ .rainSystem = try RainSystem.init(alloc, io, settings) },
        };
    }

    pub fn update(self: *ParticleSystem, width: usize, height: usize, dt: u32) void {
        switch (self.*) {
            inline else => |*system| system.update(width, height, dt),
        }
    }

    pub fn render(self: *ParticleSystem, buffer: []u32, width: usize, scale: usize) !void {
        switch (self.*) {
            .snowSystem => |*snowSystem| {
                try snow.renderFlakes(
                    &snowSystem.flakes,
                    buffer,
                    width * scale,
                    scale,
                    snowSystem.settings.color,
                );
            },
            .rainSystem => |*rainSystem| {
                try rain.renderDrops(
                    &rainSystem.drops,
                    buffer,
                    width * scale,
                    scale,
                    rainSystem.settings.color,
                );
            },
        }
    }

    pub fn resetParticles(self: *ParticleSystem) void {
        switch (self.*) {
            .snowSystem => |*snowSystem| snowSystem.resetFlakes(),
            .rainSystem => |*rainSystem| rainSystem.resetDrops(),
        }
    }

    pub fn deinit(self: *ParticleSystem) void {
        switch (self.*) {
            inline else => |*system| system.deinit(),
        }
    }
};
