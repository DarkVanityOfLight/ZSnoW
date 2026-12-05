const std = @import("std");
const flakes = @import("flakes/flake.zig");

pub const FlakeArray = std.ArrayList(flakes.Flake);

fn clearBuffer(buffer_mem: []u32) void {
    @memset(buffer_mem, 0x00000000);
}

// Float flakes
pub fn generateRandomFlake(rand: std.Random, output_width: usize, scale: usize, alloc: std.mem.Allocator) !flakes.Flake {
    const flake_int = rand.uintAtMost(u8, flakes.flake_patterns.len - 1);

    const pattern = flakes.flake_patterns[flake_int];

    const raw_exp = rand.floatExp(f64);
    const normalized_exp = std.math.clamp(raw_exp / 3.0, 0.0, 1.0); // Scale and normalize
    const dy = 0.1 + normalized_exp * (0.3 - 0.1); // Map to [0.1, 0.3]
    const dx = rand.float(f64) * 0.06 - 0.03;

    const random_scale = @max(
        rand.uintAtMost(usize, pattern.max_scale orelse 1),
        1,
    );
    const final_scale = random_scale * scale;

    const flake = try flakes.Flake.init(
        pattern,
        @floatFromInt(rand.uintAtMost(usize, output_width)),
        0,
        std.math.clamp(rand.int(u8), 0, 250),
        dy,
        dx,
        final_scale,
        alloc,
    );

    return flake;
}

pub fn updateFlakes(flake_array: *FlakeArray, height: usize, width: usize, time_delta: f64) usize {
    var removed: usize = 0;

    var i: usize = flake_array.items.len;

    while (i > 0) {
        i -= 1;
        const flake = &flake_array.items[i];

        flake.move(flake.dx * time_delta, flake.dy * time_delta);

        if (flake.x < 0 or
            flake.y < 0 or
            flake.x >= @as(f64, @floatFromInt(width)) or
            flake.y >= @as(f64, @floatFromInt(height)))
        {
            const removed_flake = flake_array.swapRemove(i);
            removed_flake.deinit();
            removed += 1;
        }
    }

    return removed;
}

pub fn renderFlakes(flake_array: *FlakeArray, buffer_mem: []u32, buffer_width: usize, scale: usize, color: u32) !void {
    clearBuffer(buffer_mem);

    for (flake_array.items) |*flake| {
        renderFlakeToBuffer(flake, buffer_mem, buffer_width, scale, color);
    }
}

pub fn spawnNewFlakes(
    rand: std.Random,
    flake_array: *FlakeArray,
    alloc: std.mem.Allocator,
    i: usize,
    output_width: usize,
    scale: usize,
    time_delta: u32,
) usize {
    const dt_seconds = @as(f64, @floatFromInt(time_delta)) / 1000.0;
    const probability = 1.0 - @exp(-0.12 * dt_seconds);

    var j = i;
    for (0..i) |_| {
        if (rand.float(f64) < probability) {
            // Create and append a flake.
            const flake = generateRandomFlake(rand, output_width, scale, alloc) catch continue;
            flake_array.append(alloc, flake) catch {
                flake.deinit();
                continue;
            };
            // Decrement the missing count only after successful insertion.
            j -= 1;
        }
    }

    return j;
}

fn taintZ(color: u32, z: u8) u32 {
    const alpha: u32 = 255 - @as(u32, z) / 2;
    const shade: u32 = 255 - @as(u32, z) / 4;

    const r = (color >> 16) & 0xff;
    const g = (color >> 8) & 0xff;
    const b = color & 0xff;

    // Shade, then premultiply by alpha.
    const pr = (r * shade / 255) * alpha / 255;
    const pg = (g * shade / 255) * alpha / 255;
    const pb = (b * shade / 255) * alpha / 255;

    return (alpha << 24) | (pr << 16) | (pg << 8) | pb;
}

// Check if a pixel is on in the pattern
fn sample(flake: *const flakes.Flake, x: isize, y: isize, scale: usize) f64 {
    if (x < 0 or y < 0) return 0;
    const row = @as(usize, @intCast(y)) / scale;
    const column = @as(usize, @intCast(x)) / scale;
    if (row >= flake.pattern.pattern.len) return 0;
    if (column >= flake.pattern.pattern[row].len) return 0;
    return if (flake.pattern.pattern[row][column]) 1 else 0;
}

// Calculate the coverage of a pixel given, position x, y
// fractional offsets u, v(x, y offset)
// and the original flake mask
fn coverage(flake: *const flakes.Flake, x: usize, y: usize, u: f64, v: f64, scale: usize) f64 {
    const ix: isize = @intCast(x);
    const iy: isize = @intCast(y);
    const current = (1 - u) * (1 - v) * sample(flake, ix, iy, scale);
    const left = u * (1 - v) * sample(flake, ix - 1, iy, scale);
    const up = (1 - u) * v * sample(flake, ix, iy - 1, scale);
    const upleft = u * v * sample(flake, ix - 1, iy - 1, scale);
    return current + left + up + upleft;
}

// Simulation coordinates and pattern cells are logical units; width is in pixels.
fn renderFlakeToBuffer(flake: *const flakes.Flake, m: []u32, width: usize, screen_scale: usize, color: u32) void {
    std.debug.assert(screen_scale > 0);
    if (width == 0) return;

    const height = m.len / width;

    const scale: f64 = @floatFromInt(screen_scale);
    const physical_x = flake.x * scale;
    const physical_y = flake.y * scale;

    const origin = .{
        .x = @as(usize, @intFromFloat(physical_x)),
        .y = @as(usize, @intFromFloat(physical_y)),
    };

    const fractional_x_offset = physical_x - @floor(physical_x);
    const fractional_y_offset = physical_y - @floor(physical_y);

    // Calculate the region the pattern spans
    const x0 = std.math.clamp(origin.x, 0, width);
    const y0 = std.math.clamp(origin.y, 0, height);

    const x1 = std.math.clamp(origin.x + flake.pattern.x_size * screen_scale +
        @as(usize, @intFromFloat(@ceil(fractional_x_offset))), 0, width);

    const y1 = std.math.clamp(origin.y + flake.pattern.y_size * screen_scale +
        @as(usize, @intFromFloat(@ceil(fractional_y_offset))), 0, height);

    for (y0..y1) |y| {
        for (x0..x1) |x| {
            const cov = coverage(
                flake,
                x - origin.x,
                y - origin.y,
                fractional_x_offset,
                fractional_y_offset,
                screen_scale,
            );

            if (cov == 0) continue;

            const tainted_color = taintZ(color, flake.z);
            const alpha = @as(f64, @floatFromInt(tainted_color >> 24)) * cov / 255;
            const dest = &m[y * width + x];
            var blended: u32 = 0;
            inline for (.{ 0, 8, 16, 24 }) |shift| {
                const source_channel: f64 = @floatFromInt((tainted_color >> shift) & 255);
                const dest_channel: f64 = @floatFromInt((dest.* >> shift) & 255);
                const channel: u32 = @intFromFloat(@round(@min(255, source_channel * cov + dest_channel * (1 - alpha))));
                blended |= channel << shift;
            }
            dest.* = blended;
        }
    }
}

test "rendering scales positions and patterns and clips at logical edges" {
    var items = [_]flakes.Flake{
        try flakes.Flake.init(&flakes.flake0, 2, 1, 0, 0, 0, 1, std.testing.allocator),
    };
    defer items[0].deinit();
    // Borrow stack storage for rendering; only the flake owns allocations.
    var array: FlakeArray = .empty;
    array.items = &items;
    array.capacity = items.len;

    // A 4x3 logical surface clips the right and bottom of this 3x3 pattern.
    const expected = [_]u32{
        0, 0, 0,          0,
        0, 0, 0xffffffff, 0,
        0, 0, 0,          0xffffffff,
    };
    for ([_]usize{ 1, 2, 3 }) |scale| {
        const width = 4 * scale;
        const pixels = try std.testing.allocator.alloc(u32, width * 3 * scale);
        defer std.testing.allocator.free(pixels);
        @memset(pixels, 0x12345678);
        try renderFlakes(&array, pixels, width, scale, 0xFFFFFF);
        for (pixels, 0..) |pixel, i| {
            const logical_x = (i % width) / scale;
            const logical_y = (i / width) / scale;
            try std.testing.expectEqual(expected[logical_y * 4 + logical_x], pixel);
        }
    }
}
