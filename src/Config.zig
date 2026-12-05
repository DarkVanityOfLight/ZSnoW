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
    InvalidParticle,
};

pub fn parseCli(ctx: CommandContext) !Self {
    const s = ctx.flag("ignore", []const u8);
    const outputs = std.mem.tokenizeScalar(u8, s, ',');

    const speed_multiplier_s = ctx.flag("speed", []const u8);
    const speed_multiplier = std.fmt.parseFloat(f32, speed_multiplier_s) catch {
        std.log.err("Invalid speed argument {s} is not a float", .{speed_multiplier_s});
        return OptionError.InvalidSpeed;
    };

    if (speed_multiplier <= 0 or std.math.isNan(speed_multiplier)) {
        std.log.err("Invalid speed argument {s} is non positive or NaN", .{speed_multiplier_s});
        return OptionError.InvalidSpeed;
    }

    const n_particles = ctx.flag("particles", usize);

    const scale = ctx.flag("scale", usize);
    if (scale == 0) {
        std.log.err("Scale needs to be >= 1", .{});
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
        std.log.err("Invalid layer, must be background, bottom, top, overlay", .{});
        return OptionError.InvalidParticle;
    };

    return .{
        .ignored_outputs = outputs,
        .speed_multiplier = speed_multiplier,
        .n_particles = n_particles,
        .scale = scale,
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
        .description = "Particle speed multiplier (positive number)",
        .type = .String,
        .default_value = .{ .String = "1.0" },
    });

    try root.addFlag(.{
        .name = "particles",
        .description = "Maximum number of particles per output",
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
        .description = "The layer to draw snow on, background, bottom, top or overlay",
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
