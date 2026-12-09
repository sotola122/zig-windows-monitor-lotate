const std = @import("std");

pub fn build(b: *std.Build) void {
    // Tests follow -Dtarget (native by default).
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    // build.zig.zon is the only place the version is written down.
    const options = b.addOptions();
    options.addOption([]const u8, "version", manifestVersion(b));

    // The exe is always x86-64 Windows for the baseline CPU, never the build
    // machine's CPU: a native build on a GitHub runner used AVX-512, and the
    // released v1.1.0-v1.1.2 crashed at start with 0xC000001D (illegal
    // instruction) on CPUs without it.
    const exe_target = b.resolveTargetQuery(.{
        .cpu_arch = .x86_64,
        .os_tag = .windows,
        .abi = .gnu,
        .cpu_model = .baseline,
    });

    const exe = b.addExecutable(.{
        .name = "ScreenRotate",
        .root_source_file = b.path("src/main.zig"),
        .target = exe_target,
        .optimize = optimize,
    });
    exe.root_module.addOptions("build_options", options);

    // Link Win32 libraries
    exe.linkSystemLibrary("user32");
    exe.linkSystemLibrary("shell32");
    exe.linkSystemLibrary("advapi32");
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

    // test-logic: the OS-independent tests (src/logic.zig and the Lean
    // conformance vectors). Always built for the host, whatever -Dtarget says.
    const logic_tests = b.addTest(.{
        .root_source_file = b.path("src/test_logic.zig"),
        .target = b.graph.host,
        .optimize = optimize,
    });
    logic_tests.root_module.addAnonymousImport("vectors_orientation", .{
        .root_source_file = b.path("formal/vectors/orientation.json"),
    });
    logic_tests.root_module.addAnonymousImport("vectors_monitor", .{
        .root_source_file = b.path("formal/vectors/monitor.json"),
    });
    const run_logic_tests = b.addRunArtifact(logic_tests);
    const test_logic_step = b.step("test-logic", "Run the OS-independent logic tests");
    test_logic_step.dependOn(&run_logic_tests.step);

    // fuzz-logic: the same tests, as the target of `zig build fuzz-logic --fuzz`.
    const fuzz_logic_step = b.step("fuzz-logic", "Fuzz the monitor selection (pass --fuzz)");
    fuzz_logic_step.dependOn(&run_logic_tests.step);

    // test: everything, including the Win32 struct layout checks in
    // src/main.zig, which are meant to run on Windows.
    const exe_tests = b.addTest(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });
    exe_tests.root_module.addOptions("build_options", options);
    const run_exe_tests = b.addRunArtifact(exe_tests);
    const test_step = b.step("test", "Run all unit tests");
    test_step.dependOn(&run_exe_tests.step);
    test_step.dependOn(&run_logic_tests.step);

    // test-compile: build the tests without running them, to check a Windows
    // target from a host that cannot run it.
    const test_compile_step = b.step("test-compile", "Build the unit tests without running them");
    test_compile_step.dependOn(&exe_tests.step);
}

/// The `.version` of build.zig.zon.
fn manifestVersion(b: *std.Build) []const u8 {
    const source = b.build_root.handle.readFileAllocOptions(b.allocator, "build.zig.zon", 1 << 16, null, 1, 0) catch |err|
        std.debug.panic("cannot read build.zig.zon: {s}", .{@errorName(err)});
    const Manifest = struct { version: []const u8 };
    const manifest = std.zon.parse.fromSlice(Manifest, b.allocator, source, null, .{ .ignore_unknown_fields = true }) catch
        @panic("cannot parse build.zig.zon");
    return manifest.version;
}
