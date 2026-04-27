const std = @import("std");
const win = std.os.windows;

const winapi_cc = std.builtin.CallingConvention.winapi;

// ── Windows types ──────────────────────────────────────────────
const DWORD = win.DWORD;
const LONG = win.LONG;
const BOOL = win.BOOL;
const HWND = win.HWND;
const LPVOID = win.LPVOID;
const LPCWSTR = [*:0]const u16;
const WCHAR = u16;
const WORD = u16;
const SHORT = i16;
const UINT = win.UINT;

// ── Constants ───────────────────────────────────────────────────
const CCHDEVICENAME = 32;
const CCHFORMNAME = 32;

const DMDO_DEFAULT: DWORD = 0;
const DMDO_90: DWORD = 1;
const DMDO_180: DWORD = 2;
const DMDO_270: DWORD = 3;

const DM_DISPLAYORIENTATION: DWORD = 0x00000080;

const CDS_RESET: DWORD = 0x40000000;
const CDS_UPDATEREGISTRY: DWORD = 0x00000001;

const DISP_CHANGE_SUCCESSFUL: LONG = 0;
const DISP_CHANGE_RESTART: LONG = 1;

const ENUM_CURRENT_SETTINGS: DWORD = 0xFFFFFFFF;

const DISPLAY_DEVICE_ACTIVE: DWORD = 0x00000001;
const DISPLAY_DEVICE_PRIMARY_DEVICE: DWORD = 0x00000004;

// ── Structs ─────────────────────────────────────────────────────
const POINTL = extern struct {
    x: LONG,
    y: LONG,
};

const DevModeUnion = extern union {
    printer: extern struct {
        orientation: SHORT,
        paper_size: SHORT,
        paper_length: SHORT,
        paper_width: SHORT,
        scale: SHORT,
        copies: SHORT,
        default_source: SHORT,
        print_quality: SHORT,
    },
    display: extern struct {
        position: POINTL,
        display_orientation: DWORD,
        display_fixed_output: DWORD,
    },
};

const DEVMODEW = extern struct {
    device_name: [CCHDEVICENAME]WCHAR,
    spec_version: WORD,
    driver_version: WORD,
    size: WORD,
    driver_extra: WORD,
    fields: DWORD,
    u: DevModeUnion,
    color: SHORT,
    duplex: SHORT,
    y_resolution: SHORT,
    tt_option: SHORT,
    collate: SHORT,
    form_name: [CCHFORMNAME]WCHAR,
    log_pixels: WORD,
    bits_per_pel: DWORD,
    pels_width: DWORD,
    pels_height: DWORD,
    display_flags: DWORD,
    display_frequency: DWORD,
    icm_method: DWORD,
    icm_intent: DWORD,
    media_type: DWORD,
    dither_type: DWORD,
    reserved1: DWORD,
    reserved2: DWORD,
    panning_width: DWORD,
    panning_height: DWORD,
};

const DISPLAY_DEVICEW = extern struct {
    cb: DWORD,
    device_name: [32]WCHAR,
    device_string: [128]WCHAR,
    state_flags: DWORD,
    device_id: [128]WCHAR,
    device_key: [128]WCHAR,
};

// ── Extern functions ────────────────────────────────────────────
extern "user32" fn ChangeDisplaySettingsExW(
    lpszDeviceName: ?LPCWSTR,
    lpDevMode: ?*DEVMODEW,
    hwnd: ?HWND,
    dwFlags: DWORD,
    lParam: ?LPVOID,
) callconv(winapi_cc) LONG;

extern "user32" fn EnumDisplaySettingsW(
    lpszDeviceName: ?LPCWSTR,
    iModeNum: DWORD,
    lpDevMode: *DEVMODEW,
) callconv(winapi_cc) BOOL;

extern "user32" fn EnumDisplayDevicesW(
    lpDevice: ?LPCWSTR,
    iDevNum: DWORD,
    lpDisplayDevice: *DISPLAY_DEVICEW,
    dwFlags: DWORD,
) callconv(winapi_cc) BOOL;

// ── Public API (testable) ──────────────────────────────────────

/// Parse a rotation argument string into its DMDO constant.
/// Returns null for invalid strings.
pub fn parseRotationArg(val: []const u8) ?DWORD {
    if (std.mem.eql(u8, val, "0")) return DMDO_DEFAULT;
    if (std.mem.eql(u8, val, "90")) return DMDO_90;
    if (std.mem.eql(u8, val, "180")) return DMDO_180;
    if (std.mem.eql(u8, val, "270")) return DMDO_270;
    return null;
}

/// Determine the next orientation in a cycle.
pub fn nextOrientation(current: DWORD) DWORD {
    return switch (current) {
        DMDO_DEFAULT => DMDO_90,
        DMDO_90 => DMDO_180,
        DMDO_180 => DMDO_270,
        DMDO_270 => DMDO_DEFAULT,
        else => DMDO_90,
    };
}

/// Orientation names indexed by their DMDO value.
pub const orientation_names = [_][]const u8{ "0°", "90°", "180°", "270°" };

// ── Zero-init helper ────────────────────────────────────────────
fn zero(comptime T: type) T {
    return std.mem.zeroes(T);
}

// ── Convert fixed-size WCHAR array to sentinel-terminated slice ──
fn wcharSlice(arr: []const WCHAR) [:0]const WCHAR {
    const len = std.mem.indexOfScalar(WCHAR, arr, 0) orelse arr.len;
    return arr[0..len :0];
}

// ── Main ────────────────────────────────────────────────────────
pub fn main() !void {
    const allocator = std.heap.page_allocator;
    const stdout = std.io.getStdOut().writer();
    const stderr = std.io.getStdErr().writer();

    const args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    var target_display: ?u32 = null;
    var rotate_to: ?DWORD = null;
    var list_displays = false;
    var show_help = false;

    var i: usize = 1;
    while (i < args.len) : (i += 1) {
        const arg = args[i];
        if (std.mem.eql(u8, arg, "--help") or std.mem.eql(u8, arg, "-h")) {
            show_help = true;
        } else if (std.mem.eql(u8, arg, "--list") or std.mem.eql(u8, arg, "-l")) {
            list_displays = true;
        } else if (std.mem.eql(u8, arg, "--rotate") or std.mem.eql(u8, arg, "-r")) {
            i += 1;
            if (i >= args.len) {
                try stderr.writeAll("Error: --rotate requires an argument\n");
                try printUsage();
                return error.MissingArg;
            }
            const val = std.mem.trim(u8, args[i], " ");
            rotate_to = parseRotationArg(val) orelse {
                try stderr.print("Error: invalid rotation '{s}'. Use 0, 90, 180, or 270.\n", .{val});
                return error.InvalidArg;
            };
        } else if (std.mem.eql(u8, arg, "--display") or std.mem.eql(u8, arg, "-d")) {
            i += 1;
            if (i >= args.len) {
                try stderr.writeAll("Error: --display requires an argument\n");
                try printUsage();
                return error.MissingArg;
            }
            target_display = std.fmt.parseInt(u32, args[i], 10) catch {
                try stderr.print("Error: '{s}' is not a valid display index\n", .{args[i]});
                return error.InvalidArg;
            };
        } else {
            try stderr.print("Error: unknown option '{s}'\n", .{arg});
            try printUsage();
            return error.InvalidArg;
        }
    }

    if (show_help) return printUsage();
    if (list_displays) return listAllDisplays();

    // ── Resolve display device name ────────────────────────────
    var display_name_buf: [CCHDEVICENAME]WCHAR = undefined;
    const device_name_opt: ?LPCWSTR = if (target_display) |idx| blk: {
        var disp_dev: DISPLAY_DEVICEW = zero(DISPLAY_DEVICEW);
        disp_dev.cb = @sizeOf(DISPLAY_DEVICEW);

        if (EnumDisplayDevicesW(null, idx, &disp_dev, 0) == 0) {
            try stderr.print("Error: display index {d} not found\n", .{idx});
            return error.DisplayNotFound;
        }
        if ((disp_dev.state_flags & DISPLAY_DEVICE_ACTIVE) == 0) {
            try stderr.print("Error: display index {d} is not active\n", .{idx});
            return error.DisplayNotActive;
        }
        @memcpy(&display_name_buf, &disp_dev.device_name);
        break :blk @as([*:0]u16, @ptrCast(&display_name_buf));
    } else null;

    // ── Get current display settings ───────────────────────────
    var devmode: DEVMODEW = zero(DEVMODEW);
    devmode.size = @sizeOf(DEVMODEW);

    if (EnumDisplaySettingsW(device_name_opt, ENUM_CURRENT_SETTINGS, &devmode) == 0) {
        try stderr.writeAll("Error: failed to query current display settings\n");
        return error.EnumFailed;
    }

    // ── Determine new orientation ────────────────────────────────
    const current_orientation = devmode.u.display.display_orientation;
    const new_orientation = rotate_to orelse nextOrientation(current_orientation);

    // ── Apply rotation ───────────────────────────────────────────
    devmode.fields |= DM_DISPLAYORIENTATION;
    devmode.u.display.display_orientation = new_orientation;
    devmode.u.display.display_fixed_output = 0;

    const result = ChangeDisplaySettingsExW(
        device_name_opt,
        &devmode,
        null, // hwnd
        CDS_RESET | CDS_UPDATEREGISTRY,
        null, // lParam
    );

    if (result == DISP_CHANGE_SUCCESSFUL) {
        const o = orientation_names[@as(usize, @intCast(new_orientation))];
        try stdout.print("✓ Screen rotated to {s}\n", .{o});
    } else if (result == DISP_CHANGE_RESTART) {
        try stdout.writeAll("⚠ Restart required for this change to take effect.\n");
    } else {
        try stderr.print("Error: display change failed (code {d}). Try running as Administrator.\n", .{result});
        return error.RotationFailed;
    }
}

// ── Utility ──────────────────────────────────────────────────────

fn printUsage() !void {
    const stdout = std.io.getStdOut().writer();
    try stdout.writeAll(
        \\Screen Rotate — Windows 11 display rotation utility
        \\
        \\Usage: screen-rotate [options]
        \\
        \\Options:
        \\  -r, --rotate <0|90|180|270>   Rotate to specific orientation
        \\  -d, --display <index>          Target display by index (default: 0)
        \\  -l, --list                     List available displays
        \\  -h, --help                     Show this help message
        \\
        \\Without -r: cycles to next orientation (0° → 90° → 180° → 270° → 0°)
        \\
    );
}

fn listAllDisplays() !void {
    const stdout = std.io.getStdOut().writer();
    try stdout.writeAll("Available displays:\n");

    var index: DWORD = 0;
    var found: u32 = 0;
    while (true) {
        var disp_dev: DISPLAY_DEVICEW = zero(DISPLAY_DEVICEW);
        disp_dev.cb = @sizeOf(DISPLAY_DEVICEW);

        if (EnumDisplayDevicesW(null, index, &disp_dev, 0) == 0) break;

        const is_active = (disp_dev.state_flags & DISPLAY_DEVICE_ACTIVE) != 0;
        const is_primary = (disp_dev.state_flags & DISPLAY_DEVICE_PRIMARY_DEVICE) != 0;

        if (is_active) {
            const name_utf8 = std.unicode.utf16LeToUtf8Alloc(std.heap.page_allocator, wcharSlice(&disp_dev.device_name)) catch unreachable;
            defer std.heap.page_allocator.free(name_utf8);
            const desc_utf8 = std.unicode.utf16LeToUtf8Alloc(std.heap.page_allocator, wcharSlice(&disp_dev.device_string)) catch unreachable;
            defer std.heap.page_allocator.free(desc_utf8);

            try stdout.print("  [{d}] {s} — {s}{s}\n", .{
                index,
                name_utf8,
                desc_utf8,
                if (is_primary) " (primary)" else "",
            });
            found += 1;
        }
        index += 1;
    }

    if (found == 0) {
        try stdout.writeAll("  (no active displays found)\n");
    }
}

// ── Tests ────────────────────────────────────────────────────────

test "parseRotationArg" {
    try std.testing.expectEqual(DMDO_DEFAULT, parseRotationArg("0").?);
    try std.testing.expectEqual(DMDO_90, parseRotationArg("90").?);
    try std.testing.expectEqual(DMDO_180, parseRotationArg("180").?);
    try std.testing.expectEqual(DMDO_270, parseRotationArg("270").?);
    try std.testing.expectEqual(null, parseRotationArg("45"));
    try std.testing.expectEqual(null, parseRotationArg("invalid"));
    try std.testing.expectEqual(null, parseRotationArg(""));
}

test "nextOrientation" {
    try std.testing.expectEqual(DMDO_90, nextOrientation(DMDO_DEFAULT));
    try std.testing.expectEqual(DMDO_180, nextOrientation(DMDO_90));
    try std.testing.expectEqual(DMDO_270, nextOrientation(DMDO_180));
    try std.testing.expectEqual(DMDO_DEFAULT, nextOrientation(DMDO_270));
    // Fallback for unknown values
    try std.testing.expectEqual(DMDO_90, nextOrientation(999));
}

test "orientation_names" {
    try std.testing.expectEqualStrings("0°", orientation_names[0]);
    try std.testing.expectEqualStrings("90°", orientation_names[1]);
    try std.testing.expectEqualStrings("180°", orientation_names[2]);
    try std.testing.expectEqualStrings("270°", orientation_names[3]);
}
