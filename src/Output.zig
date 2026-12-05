const std = @import("std");
const ParticleSystem = @import("ParticleSystem.zig").ParticleSystem;
const ParticleSettings = @import("ParticleSystem.zig").Settings;
const SnowSystem = @import("SnowSystem.zig");

const LayerSurface = @import("LayerSurface.zig");
const wl = @import("wayland").client.wl;
const zwlr = @import("wayland").client.zwlr;

const Self = @This();

wl_output: *wl.Output,

uname: u32,
scale: i32 = 1,

name: ?[]const u8 = null,
running: bool = true,

particle_system: ParticleSystem,
layer_surface: ?LayerSurface = null,
alloc: std.mem.Allocator,

// These fields should be refactored away
io: std.Io,
shm: *wl.Shm,

pub fn init(alloc: std.mem.Allocator, io: std.Io, wl_output: *wl.Output, name: u32, shm: *wl.Shm, particle_system: ParticleSystem) !Self {
    return .{
        .wl_output = wl_output,
        .uname = name,
        .particle_system = particle_system,
        .alloc = alloc,
        .io = io,
        .shm = shm,
    };
}

pub fn setName(self: *Self, name: [*:0]const u8) !void {
    const replacement = try self.alloc.dupe(u8, std.mem.span(name));
    if (self.name) |old| self.alloc.free(old);
    self.name = replacement;
}

pub fn activate(self: *Self, compositor: *wl.Compositor, layer_shell: *zwlr.LayerShellV1, layer: zwlr.LayerShellV1.Layer) !void {
    self.layer_surface = try LayerSurface.init(
        compositor,
        layer_shell,
        self,
        self.scale,
        layer,
    );
    self.running = true;
    self.layer_surface.?.listenConfig();
}

pub fn deactivate(self: *Self) void {
    self.running = false;
    if (self.layer_surface) |*s| {
        s.deinit();
        self.layer_surface = null;
    }
}

pub fn deinit(self: *Self) void {
    self.deactivate();

    if (self.name) |name|
        self.alloc.free(name);

    self.wl_output.release();

    self.particle_system.deinit();
}
