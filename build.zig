const std = @import("std");

const Scanner = @import("wayland").Scanner;

// Although this function looks imperative, note that its job is to
// declaratively construct a build graph that will be executed by an external
// runner.
pub fn build(b: *std.Build) void {
    // Standard target options allows the person running `zig build` to choose
    // what target to build for. Here we do not override the defaults, which
    // means any target is allowed, and the default is native. Other options
    // for restricting supported target set are available.
    const target = b.standardTargetOptions(.{});

    // Standard optimization options allow the person running `zig build` to select
    // between Debug, ReleaseSafe, ReleaseFast, and ReleaseSmall. Here we do not
    // set a preferred release mode, allowing the user to decide how to optimize.
    const optimize = b.standardOptimizeOption(.{});

    const scanner = Scanner.create(b, .{});
    const wayland = b.createModule(.{ .root_source_file = scanner.result });

    scanner.addSystemProtocol("stable/xdg-shell/xdg-shell.xml");
    scanner.addCustomProtocol(.{ .cwd_relative = "/usr/share/wlr-protocols/unstable/wlr-layer-shell-unstable-v1.xml" });

    scanner.generate("wl_compositor", 6);
    scanner.generate("wl_shm", 2);
    scanner.generate("wl_output", 4);
    scanner.generate("xdg_wm_base", 1);
    scanner.generate("zwlr_layer_shell_v1", 4);

    const exe = b.addExecutable(.{
        .name = "zsnow",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .target = target,
            .optimize = optimize,
            .link_libc = true,
        }),
    });

    exe.root_module.addImport("wayland", wayland);
    exe.root_module.linkSystemLibrary("wayland-client", .{});

    const zli_dep = b.dependency("zli", .{ .target = target, .optimize = optimize });
    exe.root_module.addImport("zli", zli_dep.module("zli"));

    //scanner.addCSource(exe);

    // This declares intent for the executable to be installed into the
    // standard location when the user invokes the "install" step (the default
    // step when running `zig build`).
    b.installArtifact(exe);

    // This *creates* a Run step in the build graph, to be executed when another
    // step is evaluated that depends on it. The next line below will establish
    // such a dependency.
    const run_cmd = b.addRunArtifact(exe);

    // By making the run step depend on the install step, it will be run from the
    // installation directory rather than directly from within the cache directory.
    // This is not necessary, however, if the application depends on other installed
    // files, this ensures they will be present and in the expected location.
    run_cmd.step.dependOn(b.getInstallStep());

    // This allows the user to pass arguments to the application in the build
    // command itself, like this: `zig build run -- arg1 arg2 etc`
    if (@hasDecl(std.Build.Step.Run, "addPassthruArgs")) {
        run_cmd.addPassthruArgs();
    } else if (b.args) |args| {
        run_cmd.addArgs(args);
    }

    // This creates a build step. It will be visible in the `zig build --help` menu,
    // and can be selected like this: `zig build run`
    // This will evaluate the `run` step rather than the default, which is "install".
    const run_step = b.step("run", "Run the app");
    run_step.dependOn(&run_cmd.step);

    const unit_tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/SnowSystem.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    const run_tests = b.addRunArtifact(unit_tests);
    const test_step = b.step("test", "Run particle and CLI tests");
    test_step.dependOn(&run_tests.step);
    const rain_tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/rain.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });
    test_step.dependOn(&b.addRunArtifact(rain_tests).step);

    // Exercise zli's conversions as well as our validation, without a desktop.
    for ([_][2][]const u8{
        .{ "--particles", "-1" },
        .{ "--scale", "-1" },
        .{ "--scale", "0" },
        .{ "--speed", "0" },
        .{ "--speed", "-1" },
        .{ "--speed", "nan" },
        .{ "--speed", "inf" },
        .{ "--speed", "1e100" },
    }) |args| {
        const check = b.addRunArtifact(exe);
        check.addArgs(&args);
        check.removeEnvironmentVariable("WAYLAND_SOCKET");
        check.setEnvironmentVariable("WAYLAND_DISPLAY", "/dev/null");
        check.expectExitCode(1);
        check.expectStdErrMatch(args[0]);
        test_step.dependOn(&check.step);
    }
}
