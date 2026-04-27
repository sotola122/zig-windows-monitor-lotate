const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const exe = b.addExecutable(.{
        .name = "ScreenRotate",
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    // Link Win32 libraries
    exe.linkSystemLibrary("user32");
    exe.linkSystemLibrary("shell32");
    // kernel32 is auto-linked on Windows

    // Add VERSIONINFO resource (helps with antivirus false positives)
    exe.addWin32ResourceFile(.{ .file = b.path("resources/app.rc") });

    // Set subsystem to Windows (no console window for GUI app)
    exe.subsystem = .Windows;

    // Reduce memory: smaller stack (default 1MB → 128KB)
    exe.stack_size = 131072; // 128KB

    // Optimize for size: GC unused functions at link time
    exe.link_function_sections = true;
    exe.link_data_sections = true;
    exe.link_gc_sections = true;

    b.installArtifact(exe);

    // Run step (for testing on Windows)
    const run_cmd = b.addRunArtifact(exe);
    run_cmd.step.dependOn(b.getInstallStep());
    if (b.args) |args| run_cmd.addArgs(args);

    const run_step = b.step("run", "Run the app");
    run_step.dependOn(&run_cmd.step);

    // Test step
    const exe_unit_tests = b.addTest(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });
    exe_unit_tests.addWin32ResourceFile(.{ .file = b.path("resources/app.rc") });
    const run_exe_unit_tests = b.addRunArtifact(exe_unit_tests);
    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&run_exe_unit_tests.step);
}
