const std = @import("std");

pub const Coordinates = struct { x: usize, y: usize };

pub const Raindrop = struct {
    x: f64,
    y: f64,
    z: u8,
    dy: f64,
    dx: f64,
    scale: usize,
    length: usize,

    // dx, dy to move
    // FIXME: Check that we don't overflow
    pub fn move(self: *Raindrop, dx: f64, dy: f64) void {
        self.x = self.x + dx;
        self.y = self.y + dy;
    }

    pub fn normalizeCoordinates(self: Raindrop) Coordinates {
        const x: usize = @intFromFloat(self.x);
        const y: usize = @intFromFloat(self.y);
        return Coordinates{ .x = x, .y = y };
    }

    pub fn normalizeX(self: Raindrop) usize {
        return @intFromFloat(self.x);
    }

    pub fn normalizeY(self: Raindrop) usize {
        return @intFromFloat(self.y);
    }
};

pub const DropArray = std.ArrayList(Raindrop);

fn clearBuffer(buffer_mem: []u32) void {
    @memset(buffer_mem, 0x00000000);
}

pub fn generateRandomDrop(rand: std.Random, output_width: usize, scale: usize) Raindrop {
    std.debug.assert(output_width > 0);
    const raw_exp = rand.floatExp(f64);
    const normalized_exp = std.math.clamp(raw_exp / 3.0, 0.0, 1.0); // Scale and normalize
    const dy = 0.1 + normalized_exp * (0.3 - 0.1); // Map to [0.1, 0.3]

    return Raindrop{
        .x = @floatFromInt(rand.uintLessThan(usize, output_width)),
        .y = 0,
        .z = std.math.clamp(rand.int(u8), 0, 250),
        .scale = scale,
        .dx = 0,
        .dy = dy,
        .length = 10,
    };
}

pub fn updateDrops(drop_array: *DropArray, height: usize, time_delta: f64) usize {
    var removed: usize = 0;
    var i: usize = drop_array.items.len;

    while (i > 0) {
        i -= 1;
        const drop = &drop_array.items[i];

        drop.move(drop.dx * time_delta, drop.dy * time_delta);

        // A large finite speed can move a drop beyond the range of usize.
        if (drop.y >= @as(f64, @floatFromInt(height))) {
            _ = drop_array.swapRemove(i);
            removed += 1;
        }
    }

    return removed;
}

pub fn renderDrops(flake_array: *DropArray, buffer_mem: []u32, buffer_width: usize, scale: usize, color: u32) !void {
    clearBuffer(buffer_mem);

    for (flake_array.items) |flake| {
        renderDropToBuffer(flake, buffer_mem, buffer_width, scale, color);
    }
}

pub fn spawnNewFlakes(
    rand: std.Random,
    drop_array: *DropArray,
    alloc: std.mem.Allocator,
    i: usize,
    output_width: usize,
    scale: usize,
) usize {
    if (output_width == 0) return i;
    var j = i;
    for (0..i) |_| {
        if (rand.uintAtMost(u16, 1000) >= 999) {
            const drop = generateRandomDrop(rand, output_width, scale);
            drop_array.append(alloc, drop) catch {
                continue;
            };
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

// Simulation coordinates and pattern cells are logical units; width is in pixels.
fn renderDropToBuffer(drop: Raindrop, buffer: []u32, width: usize, scale: usize, color: u32) void {
    std.debug.assert(scale > 0);
    if (width == 0) return;
    const logical_width = width / scale;
    const logical_height = (buffer.len / width) / scale;
    if (!std.math.isFinite(drop.x) or !std.math.isFinite(drop.y) or
        drop.x < 0 or drop.y < 0 or
        drop.x >= @as(f64, @floatFromInt(logical_width)) or
        drop.y >= @as(f64, @floatFromInt(logical_height))) return;

    const coordinate = drop.normalizeCoordinates();
    const tainted_color = taintZ(color, drop.z);
    const visible_length = @min(drop.length, logical_height - coordinate.y);
    const x = coordinate.x * scale;
    for (0..visible_length) |i| {
        const y = (coordinate.y + i) * scale;
        for (0..scale) |dy| {
            const start = (y + dy) * width + x;
            @memset(buffer[start..][0..scale], tainted_color);
        }
    }
}

test "rain expires drops that move beyond integer coordinates" {
    var drops: DropArray = .empty;
    defer drops.deinit(std.testing.allocator);
    var prng = std.Random.DefaultPrng.init(42);
    try drops.append(std.testing.allocator, generateRandomDrop(prng.random(), 1920, 1));
    try std.testing.expectEqual(@as(usize, 1), updateDrops(&drops, 1080, 16 * 1e30));
    try std.testing.expectEqual(@as(usize, 0), drops.items.len);
}

test "rain clips at logical edges and scales pixels" {
    var drop = Raindrop{ .x = 3, .y = 2, .z = 0, .dx = 0, .dy = 0.1, .scale = 1, .length = 3 };
    for ([_]usize{ 1, 2, 3 }) |scale| {
        const width = 4 * scale;
        const buffer = try std.testing.allocator.alloc(u32, width * 3 * scale);
        defer std.testing.allocator.free(buffer);
        @memset(buffer, 0);
        renderDropToBuffer(drop, buffer, width, scale, 0xFFFFFF);
        for (buffer, 0..) |pixel, i| {
            const expected: u32 = if ((i % width) / scale == 3 and (i / width) / scale == 2) 0xFFFFFFFF else 0;
            try std.testing.expectEqual(expected, pixel);
        }
        @memset(buffer, 0);
        drop.x = 4;
        renderDropToBuffer(drop, buffer, width, scale, 0xFFFFFF);
        drop.x = 3;
        drop.y = 3;
        renderDropToBuffer(drop, buffer, width, scale, 0xFFFFFF);
        drop.y = 2;
        for (buffer) |pixel| try std.testing.expectEqual(@as(u32, 0), pixel);
    }
}

test "rain spawning stays within width and skips zero width" {
    var prng = std.Random.DefaultPrng.init(42);
    for (0..100) |_| {
        const drop = generateRandomDrop(prng.random(), 1, 1);
        try std.testing.expectEqual(@as(f64, 0), drop.x);
    }
    var drops: DropArray = .empty;
    defer drops.deinit(std.testing.allocator);
    try std.testing.expectEqual(@as(usize, 10), spawnNewFlakes(prng.random(), &drops, std.testing.allocator, 10, 0, 1));
    try std.testing.expectEqual(@as(usize, 0), drops.items.len);
}
