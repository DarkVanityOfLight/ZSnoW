const std = @import("std");
const flakes = @import("flakes/flake.zig");

pub const FlakeArray = std.ArrayList(flakes.Flake);

fn clearBuffer(buffer_mem: []u32) void {
    @memset(buffer_mem, 0x00000000);
}

// Float flakes
pub fn generateRandomFlake(rand: std.Random, output_width: usize, scale: usize) flakes.Flake {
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

    return flakes.Flake{
        .pattern = pattern,
        .x = @floatFromInt(rand.uintAtMost(usize, output_width)),
        .y = 0,
        .z = std.math.clamp(rand.int(u8), 0, 250),
        .dy = dy,
        .dx = dx,
        .scale = final_scale,
    };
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
            _ = flake_array.swapRemove(i);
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
            const flake = generateRandomFlake(rand, output_width, scale);
            flake_array.appendAssumeCapacity(flake);
            // Decrement the missing count only after successful insertion.
            j -= 1;
        }
    }

    return j;
}

fn depthOpacity(z: u8) f64 {
    // Keep nearby flakes bright and fade distant ones by at most 10%.
    const depth = @as(f64, @floatFromInt(z)) / 255.0;
    return 1.0 - 0.10 * depth * depth;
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

// Keep the same sharpness at integer positions. A radius of 4 * edge
// gives slope -1/2 there, so neighboring pixels join smoothly.
fn outerWeight(distance: f64) f64 {
    const edge = 0.155;
    const d = @min(1.0, distance / (4 * edge));
    const remaining = 1 - d;
    // Spread the change more evenly across the step without changing the
    // value or slope at either end of the quadratic falloff.
    return edge * remaining * remaining * (1 + 2 * d * d * remaining);
}

fn weights(t: f64) [4]f64 {
    const left = outerWeight(t);
    const right = outerWeight(1 - t);
    // Keep unit coverage and the exact subpixel center for offsets -1 to 2.
    return .{ left, 1 - t - 2 * left + right, t - 2 * right + left, right };
}

fn coverage(flake: *const flakes.Flake, x: isize, y: isize, wx: [4]f64, wy: [4]f64, scale: usize) f64 {
    var total: f64 = 0;
    for (wy, 0..) |vertical, j| {
        var row: f64 = 0;
        for (wx, 0..) |horizontal, i| {
            row += horizontal * sample(
                flake,
                x + 1 - @as(isize, @intCast(i)),
                y + 1 - @as(isize, @intCast(j)),
                scale,
            );
        }
        total += vertical * row;
    }
    return total;
}

// Simulation coordinates and pattern cells are logical units; width is in pixels.
fn renderFlakeToBuffer(flake: *const flakes.Flake, m: []u32, width: usize, screen_scale: usize, color: u32) void {
    std.debug.assert(screen_scale > 0);
    if (width == 0) return;

    const height = m.len / width;

    const fscale: f64 = @floatFromInt(screen_scale);
    const physical_x = flake.x * fscale;
    const physical_y = flake.y * fscale;

    const cell_scale = screen_scale * flake.scale;

    const origin = .{
        .x = @as(usize, @intFromFloat(physical_x)),
        .y = @as(usize, @intFromFloat(physical_y)),
    };

    const wx = weights(physical_x - @floor(physical_x));
    const wy = weights(physical_y - @floor(physical_y));
    const opacity = depthOpacity(flake.z);
    const source = 0xff000000 | color;

    const x0 = @min(width, origin.x -| 1);
    const y0 = @min(height, origin.y -| 1);

    const x1 = @min(
        width,
        origin.x + flake.pattern.x_size * cell_scale + 2,
    );

    const y1 = @min(
        height,
        origin.y + flake.pattern.y_size * cell_scale + 2,
    );

    for (y0..y1) |y| {
        for (x0..x1) |x| {
            const cov = coverage(
                flake,
                @as(isize, @intCast(x)) - @as(isize, @intCast(origin.x)),
                @as(isize, @intCast(y)) - @as(isize, @intCast(origin.y)),
                wx,
                wy,
                cell_scale,
            );
            if (cov == 0) continue;

            // Premultiply once, after combining depth and subpixel coverage.
            const alpha = opacity * cov;
            const dest = &m[y * width + x];
            var blended: u32 = 0;
            inline for (.{ 0, 8, 16, 24 }) |shift| {
                const source_channel: f64 = @floatFromInt((source >> shift) & 255);
                const dest_channel: f64 = @floatFromInt((dest.* >> shift) & 255);
                const channel: u32 = @intFromFloat(@round(source_channel * alpha + dest_channel * (1 - alpha)));
                blended |= channel << shift;
            }
            dest.* = blended;
        }
    }
}

fn testFlake(pattern: *const flakes.FlakePattern, x: f64, y: f64, scale: usize) flakes.Flake {
    return .{ .pattern = pattern, .x = x, .y = y, .z = 0, .dx = 0, .dy = 0, .scale = scale };
}

test "rendering scales positions and patterns and clips at logical edges" {
    var items = [_]flakes.Flake{
        testFlake(&flakes.flake0, 2, 1, 1),
    };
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
            // Even an isolated lit cell retains at least (2/3)^2 coverage.
            try std.testing.expectEqual(expected[logical_y * 4 + logical_x] != 0, pixel >> 24 >= 110);
        }
    }
}

test "snow depth fades opacity while preserving white and custom colors" {
    var flake = testFlake(&flakes.mc_flake2, 1.5, 1.5, 4);

    // The center is fully covered even at this half-pixel offset.
    const center = 3 * 7 + 3;
    for ([_]u8{ 0, 125, 250 }, [_]u32{ 255, 249, 230 }) |z, alpha| {
        flake.z = z;
        var pixels: [49]u32 = @splat(0);
        renderFlakeToBuffer(&flake, &pixels, 7, 1, 0xffffff);
        try std.testing.expectEqual(alpha, pixels[center] >> 24);
        for (pixels) |pixel| {
            // Premultiplied white has equal channels, including at the edges.
            try std.testing.expectEqual((pixel >> 24) * 0x01010101, pixel);
        }
    }

    flake.z = 250;
    var pixels: [49]u32 = @splat(0);
    renderFlakeToBuffer(&flake, &pixels, 7, 1, 0xff8000);
    try std.testing.expectEqual(@as(u32, 0xe6e67400), pixels[center]);
}

test "equal sideways steps produce similar changes across pixel boundaries" {
    for ([_]*const flakes.FlakePattern{ &flakes.mc_flake2, &flakes.flake0, &flakes.flake1 }) |pattern| {
        var flake = testFlake(pattern, 2, 2, 1);
        var previous: [16 * 16]u32 = @splat(0);
        renderFlakeToBuffer(&flake, &previous, 16, 1, 0xffffff);

        // A correct center of mass can still hide a pause followed by a jump.
        // Compare how much the full opacity profile changes at each 1/8 px step.
        var smallest = std.math.inf(f64);
        var largest: f64 = 0;
        for (0..16) |_| {
            flake.move(0.125, 0);
            var pixels: [16 * 16]u32 = @splat(0);
            renderFlakeToBuffer(&flake, &pixels, 16, 1, 0xffffff);
            var change: f64 = 0;
            for (previous, pixels) |a, b| {
                const delta = @as(f64, @floatFromInt(a >> 24)) - @as(f64, @floatFromInt(b >> 24));
                change += delta * delta;
            }
            const distance = @sqrt(change);
            smallest = @min(smallest, distance);
            largest = @max(largest, distance);
            previous = pixels;
        }
        try std.testing.expect(smallest > 0);
        try std.testing.expect(largest < 1.4 * smallest);
    }
}

test "single pixel flake moves continuously with stable brightness" {
    var flake = testFlake(&flakes.mc_flake2, 0, 0, 1);
    var min_energy: f64 = std.math.inf(f64);
    var max_energy: f64 = 0;
    for (0..33) |step| {
        const pos = 2 + @as(f64, @floatFromInt(step)) / 16;
        flake.x = pos;
        flake.y = pos;
        var pixels: [49]u32 = @splat(0);
        renderFlakeToBuffer(&flake, &pixels, 7, 1, 0xffffff);
        var sum: f64 = 0;
        var moment: f64 = 0;
        var energy: f64 = 0;
        for (pixels, 0..) |pixel, i| {
            const alpha: f64 = @floatFromInt(pixel >> 24);
            sum += alpha;
            moment += alpha * @as(f64, @floatFromInt(i % 7));
            energy += alpha * alpha;
        }
        try std.testing.expectApproxEqAbs(255.0, sum, 5.0);
        try std.testing.expectApproxEqAbs(pos, moment / sum, 0.02);
        min_energy = @min(min_energy, energy);
        max_energy = @max(max_energy, energy);
    }
    try std.testing.expect(max_energy / min_energy < 1.2);
}
