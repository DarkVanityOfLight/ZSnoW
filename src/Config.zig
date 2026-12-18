const std = @import("std");

const zli = @import("zli");
const CommandContext = @import("zli").CommandContext;
const ParticleSettings = @import("ParticleSystem.zig").Settings;
const Layer = @import("wayland").client.zwlr.LayerShellV1.Layer;

const ExecFn = *const fn (ctx: CommandContext) anyerror!void;

const Self = @This();

pub const ParticleType = enum { snow, rain };

ignored_outputs: std.mem.TokenIterator(u8, .scalar),
speed_multiplier: f32,
n_particles: usize = 200,
scale: usize = 1,
color: u32 = 0xFFFFFF,
t: ParticleType = .snow,
layer: Layer = .background,

const OptionError = error{
    InvalidScale,
    InvalidSpeed,
    InvalidColor,
    InvalidParticleCount,
    InvalidParticle,
    InvalidLayer,
};

pub fn parseCli(ctx: CommandContext) !Self {
    const s = ctx.flag("ignore", []const u8);
    const outputs = std.mem.tokenizeScalar(u8, s, ',');

    const speed_text = ctx.flag("speed", []const u8);
    const speed_multiplier = std.fmt.parseFloat(f32, speed_text) catch std.math.nan(f32);
    if (!std.math.isFinite(speed_multiplier) or speed_multiplier <= 0) {
        std.log.err("--speed must be a positive finite number, got '{s}'", .{speed_text});
        return OptionError.InvalidSpeed;
    }

    // zli stores integer flags as i32. Validate before converting to usize.
    const n_particles = ctx.flag("particles", i32);
    if (n_particles < 0) {
        std.log.err("--particles must be at least 0, got {d}", .{n_particles});
        return OptionError.InvalidParticleCount;
    }

    const scale = ctx.flag("scale", i32);
    if (scale < 1) {
        std.log.err("--scale must be at least 1, got {d}", .{scale});
        return OptionError.InvalidScale;
    }

    const color_s = ctx.flag("color", []const u8);
    if (color_s.len != 6) {
        std.log.err("Color must be exactly six hexadecimal digits (RRGGBB)", .{});
        return OptionError.InvalidColor;
    }
    for (color_s) |digit| {
        if (!std.ascii.isHex(digit)) {
            std.log.err("Color must be exactly six hexadecimal digits (RRGGBB)", .{});
            return OptionError.InvalidColor;
        }
    }
    const color = try std.fmt.parseInt(u32, color_s, 16);

    const type_s = ctx.flag("type", []const u8);
    const t = std.meta.stringToEnum(ParticleType, type_s) orelse {
        std.log.err("Invalid particle type, must be 'snow' or 'rain'", .{});
        return OptionError.InvalidParticle;
    };

    const layer_s = ctx.flag("layer", []const u8);
    const layer = std.meta.stringToEnum(Layer, layer_s) orelse {
        std.log.err("--layer must be background, bottom, top or overlay, got '{s}'", .{layer_s});
        return OptionError.InvalidLayer;
    };

    return .{
        .ignored_outputs = outputs,
        .speed_multiplier = speed_multiplier,
        .n_particles = @intCast(n_particles),
        .scale = @intCast(scale),
        .color = color,
        .t = t,
        .layer = layer,
    };
}

pub fn cliSetup(io: std.Io, gpa: std.mem.Allocator, stdin: *std.Io.Reader, stdout: *std.Io.Writer, exec_fn: ExecFn) !*zli.Command {
    const init_options = zli.InitOptions{
        .allocator = gpa,
        .io = io,
        .writer = stdout,
        .reader = stdin,
    };

    const root = try zli.Command.init(
        init_options,
        .{
            .name = "zsnow",
            .description = "Animated snow and rain for Wayland",
            .version = .{ .major = 0, .minor = 1, .patch = 0, .pre = null, .build = null },
        },
        exec_fn,
    );

    try root.addFlag(.{
        .name = "ignore",
        .description = "Comma-separated output names to ignore (OUT-1,OUT-2)",
        .type = .String,
        .default_value = .{ .String = "" },
    });

    try root.addFlag(.{
        .name = "speed",
        .description = "Particle speed multiplier (positive finite number)",
        .type = .String,
        .default_value = .{ .String = "1.0" },
    });

    try root.addFlag(.{
        .name = "particles",
        .description = "Maximum number of particles per output (integer >= 0)",
        .type = .Int,
        .default_value = .{ .Int = 200 },
    });

    try root.addFlag(.{
        .name = "scale",
        .description = "Snowflake size multiplier (integer >= 1; snow only)",
        .type = .Int,
        .default_value = .{ .Int = 1 },
    });

    try root.addFlag(.{
        .name = "color",
        .description = "Particle color as six hexadecimal digits (RRGGBB)",
        .type = .String,
        .default_value = .{ .String = "FFFFFF" },
    });

    try root.addFlag(.{
        .name = "type",
        .description = "Particle type: snow or rain",
        .type = .String,
        .default_value = .{ .String = "snow" },
    });

    try root.addFlag(.{
        .name = "layer",
        .description = "Layer for particles (background, bottom, top or overlay)",
        .type = .String,
        .default_value = .{ .String = "background" },
    });

    try root.addCommands(&.{});
    return root;
}

pub fn makeParticleSettings(self: *Self) ParticleSettings {
    return .{
        .speed = self.speed_multiplier,
        .n_particles = self.n_particles,
        .scale = self.scale,
        .color = self.color,
    };
}
