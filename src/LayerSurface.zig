const std = @import("std");

const wayland = @import("wayland");
const wl = wayland.client.wl;
const zwlr = wayland.client.zwlr;

const DoubleBuffer = @import("DoubleBuffer.zig");
const Output = @import("Output.zig");

const snow = @import("snow.zig");

const Self = @This();

surface: *wl.Surface,
input_region: *wl.Region,
layer_surface: *zwlr.LayerSurfaceV1,
double_buffer: ?DoubleBuffer = null,
frame_callback: ?*wl.Callback = null,
configured: bool,
output: *Output,

height: usize = 0,
width: usize = 0,
time: ?u32 = null,
scale: usize,

pub fn init(compositor: *wl.Compositor, layer_shell: *zwlr.LayerShellV1, output: *Output, scale: i32, layer: zwlr.LayerShellV1.Layer) !Self {
    // std.debug.assert(self.active_state == null);

    // Create a surface
    const surface = try compositor.createSurface();
    errdefer surface.destroy();
    surface.setBufferScale(scale);

    // Set input region none
    const input_region = try compositor.createRegion();
    errdefer input_region.destroy();
    surface.setInputRegion(input_region);

    // Make it a layer surface
    const layer_surface = try layer_shell.getLayerSurface(
        surface,
        output.wl_output,
        layer,
        "ZSnoW",
    );
    errdefer layer_surface.destroy();
    layer_surface.setAnchor(.{
        .top = true,
        .bottom = true,
        .left = true,
        .right = true,
    });
    layer_surface.setSize(0, 0);
    layer_surface.setExclusiveZone(-1);
    layer_surface.setKeyboardInteractivity(.none);

    return .{
        .surface = surface,
        .input_region = input_region,
        .layer_surface = layer_surface,
        .configured = false,
        .output = output,
        .scale = @intCast(scale),
    };
}

pub fn listenConfig(self: *Self) void {
    // output.active_state.?.layer_surface.setListener(*Output, layerSurfaceListener, output);
    self.layer_surface.setListener(*Self, configListener, self);
    self.surface.commit();
}

fn configListener(layer_surface: *zwlr.LayerSurfaceV1, event: zwlr.LayerSurfaceV1.Event, self: *Self) void {
    switch (event) {
        .configure => |configure| {
            std.log.debug("Received configure call for layer surface: {any}", .{configure});
            layer_surface.ackConfigure(configure.serial);

            if (self.height == event.configure.height and
                self.width == event.configure.width and
                self.double_buffer != null) return;

            const scale = self.scale;
            const buffer_width = configure.width * scale;
            const buffer_height = configure.height * scale;
            const replacement = DoubleBuffer.init(
                self.output.io,
                buffer_width,
                buffer_height,
                self.output.name orelse "ZSnoW",
                self.output.shm,
            ) catch |err| {
                std.log.err("Failed to create buffers: {s}", .{@errorName(err)});
                return;
            };

            if (self.double_buffer) |*old| old.deinit();
            self.double_buffer = replacement;
            self.double_buffer.?.listen();

            self.height = configure.height;
            self.width = configure.width;

            if (self.configured) return;

            // Need to attach buffer once to receive frame callbacks
            self.double_buffer.?.attach(self.surface);
            self.requestFrame() catch return;
            self.surface.commit();
            self.configured = true;
        },

        .closed => {
            std.log.info("Received closing call", .{});
            self.output.deactivate();
        },
    }
}

fn requestFrame(self: *Self) !void {
    if (self.frame_callback != null) return;

    const cb = try self.surface.frame();
    cb.setListener(*Self, frameCallback, self);
    self.frame_callback = cb;
}

fn frameCallback(cb: *wl.Callback, event: wl.Callback.Event, self: *Self) void {
    if (!self.output.running) return;

    // Handle future callbacks
    self.frame_callback = null;
    cb.destroy();

    // Calculate time between callbacks

    const current_time_in_ms = event.done.callback_data;
    const time_delta = if (self.time) |previous|
        @min(current_time_in_ms -% previous, 50)
    else
        0;

    self.time = current_time_in_ms;

    self.output.particle_system.update(self.width, self.height, time_delta);

    // Work on the next frame if buffer is free
    if (self.double_buffer.?.swap()) {
        self.output.particle_system.render(
            self.double_buffer.?.mem(),
            self.width,
            self.scale,
        ) catch return;

        self.double_buffer.?.attach(self.surface);
        self.surface.damage(0, 0, @intCast(self.width), @intCast(self.height));
    }

    self.requestFrame() catch |err| {
        std.log.err("Cannot schedule animation frame: {s}", .{@errorName(err)});
        self.output.running = false;
        return;
    };

    self.surface.commit();
}

pub fn deinit(self: *Self) void {
    if (self.frame_callback) |cb| {
        cb.destroy();
        self.frame_callback = null;
    }
    if (self.double_buffer) |*db|
        db.deinit();
    self.input_region.destroy();
    self.layer_surface.destroy();
    self.surface.destroy();
}
