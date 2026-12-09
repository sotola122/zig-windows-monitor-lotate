//! Pure, OS-independent decisions of ScreenRotate.
//!
//! Nothing in this file touches Win32: `main.zig` reads the display state from
//! the OS, asks these functions what to do, and applies the answer. Every
//! function here is modelled in Lean 4 (`formal/Formal/Orientation.lean`,
//! `formal/Formal/Monitor.lean`), proved there, and checked against the vectors
//! in `formal/vectors/` by `src/lean_vectors.zig`.

const std = @import("std");

// ── Orientation ────────────────────────────────────────────────

/// Direction of one rotation step. Ctrl+Alt+Right is `cw`, Ctrl+Alt+Left `ccw`.
pub const Direction = enum { cw, ccw };

/// `DMDO_*` values of `DEVMODEW.dmDisplayOrientation` (wingdi.h). Raw `u32`s,
/// not an enum: the OS hands us arbitrary values and unknown ones are part of
/// the documented behaviour below.
pub const dmdo_default: u32 = 0;
pub const dmdo_90: u32 = 1;
pub const dmdo_180: u32 = 2;
pub const dmdo_270: u32 = 3;

/// `DISPLAYCONFIG_ROTATION_*` (wingdi.h). Same four orientations, numbered 1..4.
pub const rotation_identity: u32 = 1;
pub const rotation_rotate90: u32 = 2;
pub const rotation_rotate180: u32 = 3;
pub const rotation_rotate270: u32 = 4;

/// The orientation after one step in `dir`. A `cur` that is not a `DMDO_*`
/// value is treated like `dmdo_default`: `cw` gives `dmdo_90`, `ccw` gives
/// `dmdo_270`. The result is always a valid `DMDO_*` value.
pub fn nextOrientation(dir: Direction, cur: u32) u32 {
    return switch (dir) {
        .cw => switch (cur) {
            dmdo_default => dmdo_90,
            dmdo_90 => dmdo_180,
            dmdo_180 => dmdo_270,
            dmdo_270 => dmdo_default,
            else => dmdo_90,
        },
        .ccw => switch (cur) {
            dmdo_default => dmdo_270,
            dmdo_90 => dmdo_default,
            dmdo_180 => dmdo_90,
            dmdo_270 => dmdo_180,
            else => dmdo_270,
        },
    };
}

/// `DISPLAYCONFIG_ROTATION` (1..4) to `DMDO_*` (0..3). Anything else,
/// including 0 ("not set"), maps to `dmdo_default`.
pub fn fromDisplayConfig(rotation: u32) u32 {
    return switch (rotation) {
        rotation_identity => dmdo_default,
        rotation_rotate90 => dmdo_90,
        rotation_rotate180 => dmdo_180,
        rotation_rotate270 => dmdo_270,
        else => dmdo_default,
    };
}

/// `DMDO_*` (0..3) to `DISPLAYCONFIG_ROTATION` (1..4). Anything else maps to
/// `rotation_identity`.
pub fn toDisplayConfig(dmdo: u32) u32 {
    return switch (dmdo) {
        dmdo_default => rotation_identity,
        dmdo_90 => rotation_rotate90,
        dmdo_180 => rotation_rotate180,
        dmdo_270 => rotation_rotate270,
        else => rotation_identity,
    };
}

/// The whole `SetDisplayConfig` step on a path's raw `rotation` field: read
/// it, move one step, write it back.
pub fn rotationStep(dir: Direction, rotation: u32) u32 {
    return toDisplayConfig(nextOrientation(dir, fromDisplayConfig(rotation)));
}

/// Whether going from orientation `from` to `to` exchanges the width and the
/// height of the mode (90 and 270 degrees are portrait, 0 and 180 landscape).
/// An orientation that is not a `DMDO_*` value counts as `dmdo_default`, as in
/// `nextOrientation`. Every step of `nextOrientation` is a quarter turn, so
/// the fallback path always swaps.
pub fn swapsDimensions(from: u32, to: u32) bool {
    return isPortrait(from) != isPortrait(to);
}

fn isPortrait(dmdo: u32) bool {
    return dmdo == dmdo_90 or dmdo == dmdo_270;
}

// ── Hotkeys ────────────────────────────────────────────────────

/// `RegisterHotKey` ids.
pub const hotkey_cw_right: i32 = 1;
pub const hotkey_ccw_left: i32 = 2;

/// The direction a `WM_HOTKEY` id asks for; `null` for an id we did not
/// register.
pub fn directionForHotkey(id: i32) ?Direction {
    return switch (id) {
        hotkey_cw_right => .cw,
        hotkey_ccw_left => .ccw,
        else => null,
    };
}

/// `GetLastError` after `RegisterHotKey` when another program (or another
/// ScreenRotate) already holds the key combination.
pub const error_hotkey_already_registered: u32 = 1409;

/// What startup does after trying both hotkeys. `err_*` is 0 for a hotkey that
/// registered and the `GetLastError` value otherwise.
pub const HotkeyOutcome = enum {
    /// Both registered: run.
    all,
    /// One registered: run, and warn which one is missing.
    cw_missing,
    ccw_missing,
    /// Neither registered because another program holds them: explain and exit.
    none_taken,
    /// Neither registered for another reason: report the error code and exit.
    none_other,
};

pub fn hotkeyOutcome(err_cw: u32, err_ccw: u32) HotkeyOutcome {
    if (err_cw == 0 and err_ccw == 0) return .all;
    if (err_cw == 0) return .ccw_missing;
    if (err_ccw == 0) return .cw_missing;
    if (err_cw == error_hotkey_already_registered or err_ccw == error_hotkey_already_registered) return .none_taken;
    return .none_other;
}

// ── Startup ────────────────────────────────────────────────────
// Not modelled in Lean: no orientation or monitor decision depends on them.

/// Argument the MSI puts on the Run value: start from sign-in without the
/// "ScreenRotate is running" balloon.
pub const autostart_flag = "--autostart";

fn isBlank(c: u16) bool {
    return c == ' ' or c == '\t';
}

/// True when `flag` is one of the arguments in `cmdline`, the whole string
/// `GetCommandLineW` returns. The program name (argv[0]) is skipped first: up
/// to the closing quote when quoted, else up to the first blank, so a path
/// with spaces cannot match. Arguments split at blanks outside quotes and
/// quotes are dropped; there are no backslash escapes. Other arguments are
/// ignored.
pub fn hasArg(cmdline: []const u16, comptime flag: []const u8) bool {
    var i: usize = 0;
    if (i < cmdline.len and cmdline[i] == '"') {
        i += 1;
        while (i < cmdline.len and cmdline[i] != '"') i += 1;
        if (i < cmdline.len) i += 1;
    } else {
        while (i < cmdline.len and !isBlank(cmdline[i])) i += 1;
    }
    while (true) {
        while (i < cmdline.len and isBlank(cmdline[i])) i += 1;
        if (i >= cmdline.len) return false;
        var n: usize = 0; // characters of this argument so far, while they spell `flag`
        var equal = true;
        var quoted = false;
        while (i < cmdline.len and (quoted or !isBlank(cmdline[i]))) : (i += 1) {
            const c = cmdline[i];
            if (c == '"') {
                quoted = !quoted;
                continue;
            }
            if (equal and n < flag.len and c == flag[n]) {
                n += 1;
            } else {
                equal = false;
            }
        }
        if (equal and n == flag.len) return true;
    }
}

/// While the shell refuses `Shell_NotifyIconW(NIM_ADD)` (not ready at
/// sign-in), the add is retried every `tray_retry_interval_ms` for up to
/// `tray_retry_window_ms`.
pub const tray_retry_interval_ms: u32 = 2000;
pub const tray_retry_window_ms: u32 = 120_000;
pub const tray_retry_max_attempts: u32 = tray_retry_window_ms / tray_retry_interval_ms;

/// Whether to keep retrying after `attempts_done` failed retries.
pub fn trayRetryAgain(attempts_done: u32) bool {
    return attempts_done < tray_retry_max_attempts;
}

// ── Extend new displays ────────────────────────────────────────
// Not modelled in Lean: no orientation or monitor decision depends on it.

/// `DISPLAYCONFIG_TOPOLOGY_ID` that `QueryDisplayConfig(QDC_DATABASE_CURRENT)`
/// reports: the mode Windows (or Win+P) picked. Non-exhaustive, so any value
/// this list does not name converts safely and is never acted on.
pub const Topology = enum(u32) {
    internal = 1,
    clone = 2,
    extend = 4,
    external = 8,
    _,
};

/// Wait after the last `WM_DISPLAYCHANGE` before the topology is read, so
/// that Windows has settled on the new configuration.
pub const extend_debounce_ms: u32 = 1500;

/// Whether to switch the desktop to Extend after a display change settled:
/// only when the setting is on, more display targets are connected than at
/// the previous observation, and Windows left them in Duplicate. A change
/// without a new display (Win+P, a resolution change, our own rotation) never
/// qualifies, so a user who picks Duplicate by hand keeps it.
pub fn shouldExtend(enabled: bool, previous_count: u32, current_count: u32, topology: Topology) bool {
    return enabled and current_count > previous_count and topology == .clone;
}

// ── Geometry ───────────────────────────────────────────────────

/// Virtual-desktop point. `i64` so that no sum of two 32-bit Win32 values can
/// overflow.
pub const Point = struct { x: i64, y: i64 };

/// Virtual-desktop rectangle, `left`/`top` inclusive and `right`/`bottom`
/// exclusive, as Win32 `RECT`.
pub const Rect = struct { left: i64, top: i64, right: i64, bottom: i64 };

/// Where the hit test goes when there is no foreground window to ask.
pub const origin: Point = .{ .x = 0, .y = 0 };

/// Center of a window rectangle, rounded toward `left`/`top` (integer division
/// truncates toward zero on the extent, which is non-negative for a valid
/// rectangle).
pub fn windowCenter(r: Rect) Point {
    return .{
        .x = r.left + @divTrunc(r.right - r.left, 2),
        .y = r.top + @divTrunc(r.bottom - r.top, 2),
    };
}

/// The point to hit-test: the center of the foreground window's rectangle, or
/// `origin` when there is no foreground window or its rectangle is unavailable.
pub fn hitPoint(foreground: ?Rect) Point {
    return if (foreground) |r| windowCenter(r) else origin;
}

/// `left <= x < right` and `top <= y < bottom`. An empty or inverted rectangle
/// contains nothing.
pub fn contains(r: Rect, p: Point) bool {
    return p.x >= r.left and p.x < r.right and p.y >= r.top and p.y < r.bottom;
}

/// `DISPLAYCONFIG_MODE_INFO.infoType` values.
pub const mode_info_source: u32 = 1;
pub const mode_info_target: u32 = 2;

/// `DISPLAYCONFIG_PATH_ACTIVE`.
pub const path_active: u32 = 0x00000001;

/// `DISPLAYCONFIG_PATH_*_INFO.modeInfoIdx` meaning "no mode".
pub const mode_idx_invalid: u32 = 0xFFFFFFFF;

/// Index into a mode array of `count` entries, or `null` when `idx` is the
/// invalid marker or out of range.
pub fn modeIndex(idx: u32, count: u32) ?usize {
    if (idx >= count or idx == mode_idx_invalid) return null;
    return idx;
}

pub const SourceMode = struct { x: i32, y: i32, width: u32, height: u32 };
pub const Size = struct { width: u32, height: u32 };

/// The desktop rectangle of a monitor whose top-left corner is `(x, y)`.
pub fn desktopRect(x: i32, y: i32, width: u32, height: u32) Rect {
    return .{
        .left = x,
        .top = y,
        .right = @as(i64, x) + width,
        .bottom = @as(i64, y) + height,
    };
}

/// The desktop rectangle of one display path, or `null` when the path cannot
/// take part in the hit test: it is not active, or it has no usable source
/// mode (`source`). The size is the target's active size when the path has a
/// usable target mode (`target`), otherwise the source mode's size.
pub fn pathRect(flags: u32, source: ?SourceMode, target: ?Size) ?Rect {
    if (flags & path_active == 0) return null;
    const src = source orelse return null;
    const size = target orelse Size{ .width = src.width, .height = src.height };
    return desktopRect(src.x, src.y, size.width, size.height);
}

/// The index of the path to rotate: the first entry of `rects` (one per path,
/// `null` for a path that is skipped) that contains `p`. When no entry does,
/// index 0, whether or not path 0 is usable. First match wins, so overlapping
/// monitors resolve to the lowest index.
pub fn selectPath(rects: []const ?Rect, p: Point) usize {
    for (rects, 0..) |maybe, i| {
        const r = maybe orelse continue;
        if (contains(r, p)) return i;
    }
    return 0;
}

// ── Tests ──────────────────────────────────────────────────────

const testing = std.testing;
const all_directions = [_]Direction{ .cw, .ccw };
const valid_dmdo = [_]u32{ dmdo_default, dmdo_90, dmdo_180, dmdo_270 };

fn opposite(d: Direction) Direction {
    return if (d == .cw) .ccw else .cw;
}

test "nextOrientation table" {
    const cw = [_]u32{ dmdo_90, dmdo_180, dmdo_270, dmdo_default };
    const ccw = [_]u32{ dmdo_270, dmdo_default, dmdo_90, dmdo_180 };
    for (valid_dmdo, 0..) |o, i| {
        try testing.expectEqual(cw[i], nextOrientation(.cw, o));
        try testing.expectEqual(ccw[i], nextOrientation(.ccw, o));
    }
}

test "nextOrientation treats unknown values like the default orientation" {
    for ([_]u32{ 4, 5, 7, 255, 0x8000_0000, 0xFFFF_FFFF }) |o| {
        try testing.expectEqual(nextOrientation(.cw, dmdo_default), nextOrientation(.cw, o));
        try testing.expectEqual(nextOrientation(.ccw, dmdo_default), nextOrientation(.ccw, o));
    }
}

test "nextOrientation: cw and ccw cancel, four steps are the identity" {
    for (valid_dmdo) |o| {
        for (all_directions) |d| {
            try testing.expectEqual(o, nextOrientation(opposite(d), nextOrientation(d, o)));
            var x = o;
            for (0..4) |_| x = nextOrientation(d, x);
            try testing.expectEqual(o, x);
            // Never fixes a value: every step is a real quarter turn.
            try testing.expect(nextOrientation(d, o) != o);
        }
    }
}

test "nextOrientation always yields a valid orientation" {
    var o: u32 = 0;
    while (o < 64) : (o += 1) {
        for (all_directions) |d| try testing.expect(nextOrientation(d, o) <= dmdo_270);
    }
}

test "DISPLAYCONFIG_ROTATION mapping" {
    try testing.expectEqual(dmdo_default, fromDisplayConfig(1));
    try testing.expectEqual(dmdo_90, fromDisplayConfig(2));
    try testing.expectEqual(dmdo_180, fromDisplayConfig(3));
    try testing.expectEqual(dmdo_270, fromDisplayConfig(4));
    try testing.expectEqual(@as(u32, 1), toDisplayConfig(0));
    try testing.expectEqual(@as(u32, 2), toDisplayConfig(1));
    try testing.expectEqual(@as(u32, 3), toDisplayConfig(2));
    try testing.expectEqual(@as(u32, 4), toDisplayConfig(3));
}

test "DISPLAYCONFIG_ROTATION mapping is a bijection on the valid values" {
    for (valid_dmdo) |o| try testing.expectEqual(o, fromDisplayConfig(toDisplayConfig(o)));
    var r: u32 = rotation_identity;
    while (r <= rotation_rotate270) : (r += 1) {
        try testing.expectEqual(r, toDisplayConfig(fromDisplayConfig(r)));
    }
}

test "DISPLAYCONFIG_ROTATION mapping sends unknown values to the default" {
    for ([_]u32{ 0, 5, 6, 7, 0xFFFF_FFFF }) |r| try testing.expectEqual(dmdo_default, fromDisplayConfig(r));
    for ([_]u32{ 4, 5, 7, 0xFFFF_FFFF }) |o| try testing.expectEqual(rotation_identity, toDisplayConfig(o));
}

test "rotationStep: four steps return to the start, opposite steps cancel" {
    var r: u32 = rotation_identity;
    while (r <= rotation_rotate270) : (r += 1) {
        for (all_directions) |d| {
            var x = r;
            for (0..4) |_| x = rotationStep(d, x);
            try testing.expectEqual(r, x);
            try testing.expectEqual(r, rotationStep(opposite(d), rotationStep(d, r)));
        }
    }
}

test "rotationStep from an unset rotation lands on a valid one" {
    // 0 is read as the default orientation, so a cw step gives ROTATE90.
    try testing.expectEqual(rotation_rotate90, rotationStep(.cw, 0));
    try testing.expectEqual(rotation_rotate270, rotationStep(.ccw, 0));
    try testing.expectEqual(rotation_rotate90, rotationStep(.cw, 9));
}

test "swapsDimensions iff the quarter-turn parity changes" {
    for (valid_dmdo) |a| {
        for (valid_dmdo) |b| {
            try testing.expectEqual((a % 2) != (b % 2), swapsDimensions(a, b));
        }
    }
}

test "swapsDimensions: every step of nextOrientation swaps" {
    var o: u32 = 0;
    while (o < 16) : (o += 1) {
        for (all_directions) |d| try testing.expect(swapsDimensions(o, nextOrientation(d, o)));
    }
    try testing.expect(swapsDimensions(0xFFFF_FFFF, dmdo_90));
}

test "hotkey ids" {
    try testing.expectEqual(Direction.cw, directionForHotkey(hotkey_cw_right).?);
    try testing.expectEqual(Direction.ccw, directionForHotkey(hotkey_ccw_left).?);
    for ([_]i32{ 0, 3, -1, 100, std.math.maxInt(i32), std.math.minInt(i32) }) |id| {
        try testing.expectEqual(@as(?Direction, null), directionForHotkey(id));
    }
}

test "hotkeyOutcome" {
    const taken = error_hotkey_already_registered;
    try testing.expectEqual(HotkeyOutcome.all, hotkeyOutcome(0, 0));
    try testing.expectEqual(HotkeyOutcome.ccw_missing, hotkeyOutcome(0, taken));
    try testing.expectEqual(HotkeyOutcome.cw_missing, hotkeyOutcome(taken, 0));
    try testing.expectEqual(HotkeyOutcome.cw_missing, hotkeyOutcome(5, 0));
    try testing.expectEqual(HotkeyOutcome.none_taken, hotkeyOutcome(taken, taken));
    try testing.expectEqual(HotkeyOutcome.none_taken, hotkeyOutcome(5, taken));
    try testing.expectEqual(HotkeyOutcome.none_other, hotkeyOutcome(5, 87));
}

const wide = std.unicode.utf8ToUtf16LeStringLiteral;

test "hasArg finds the autostart flag after a quoted exe path with spaces" {
    try testing.expect(hasArg(wide("\"C:\\Users\\A B\\AppData\\Local\\Programs\\ScreenRotate\\ScreenRotate.exe\" --autostart"), autostart_flag));
    try testing.expect(hasArg(wide("\"C:\\Program Files\\ScreenRotate.exe\" --autostart"), autostart_flag));
}

test "hasArg: unquoted exe path, extra blanks, tabs, flag among other arguments" {
    try testing.expect(hasArg(wide("ScreenRotate.exe --autostart"), autostart_flag));
    try testing.expect(hasArg(wide("ScreenRotate.exe     --autostart   "), autostart_flag));
    try testing.expect(hasArg(wide("ScreenRotate.exe\t--autostart"), autostart_flag));
    try testing.expect(hasArg(wide("\"C:\\a b\\ScreenRotate.exe\"   --foo   --autostart --bar"), autostart_flag));
    try testing.expect(hasArg(wide("ScreenRotate.exe --foo \"bar baz\" --autostart"), autostart_flag));
    try testing.expect(hasArg(wide("ScreenRotate.exe \"--autostart\""), autostart_flag));
}

test "hasArg: no flag" {
    try testing.expect(!hasArg(wide(""), autostart_flag));
    try testing.expect(!hasArg(wide("ScreenRotate.exe"), autostart_flag));
    try testing.expect(!hasArg(wide("\"C:\\a b\\ScreenRotate.exe\""), autostart_flag));
    try testing.expect(!hasArg(wide("\"C:\\a b\\ScreenRotate.exe\"   "), autostart_flag));
    // Other arguments are ignored.
    try testing.expect(!hasArg(wide("ScreenRotate.exe --other"), autostart_flag));
    // Whole arguments only: no prefix, suffix or substring match.
    try testing.expect(!hasArg(wide("ScreenRotate.exe --autostar"), autostart_flag));
    try testing.expect(!hasArg(wide("ScreenRotate.exe --autostart2"), autostart_flag));
    try testing.expect(!hasArg(wide("ScreenRotate.exe x--autostart"), autostart_flag));
    try testing.expect(!hasArg(wide("ScreenRotate.exe --autostart=1"), autostart_flag));
    try testing.expect(!hasArg(wide("ScreenRotate.exe \"--autostart other\""), autostart_flag));
}

test "hasArg never takes the program name for an argument" {
    try testing.expect(!hasArg(wide("--autostart"), autostart_flag));
    try testing.expect(!hasArg(wide("\"--autostart\""), autostart_flag));
    try testing.expect(!hasArg(wide("\"C:\\x\\--autostart\" "), autostart_flag));
}

test "tray retry: every 2 s for 2 minutes" {
    try testing.expectEqual(@as(u32, 60), tray_retry_max_attempts);
    try testing.expect(trayRetryAgain(0));
    try testing.expect(trayRetryAgain(tray_retry_max_attempts - 1));
    try testing.expect(!trayRetryAgain(tray_retry_max_attempts));
    try testing.expect(!trayRetryAgain(std.math.maxInt(u32)));
}

test "Topology ids are the DISPLAYCONFIG_TOPOLOGY_ID values" {
    try testing.expectEqual(@as(u32, 1), @intFromEnum(Topology.internal));
    try testing.expectEqual(@as(u32, 2), @intFromEnum(Topology.clone));
    try testing.expectEqual(@as(u32, 4), @intFromEnum(Topology.extend));
    try testing.expectEqual(@as(u32, 8), @intFromEnum(Topology.external));
}

/// Every topology, including values `DISPLAYCONFIG_TOPOLOGY_ID` does not define.
const all_topologies = [_]Topology{
    .internal,
    .clone,
    .extend,
    .external,
    @enumFromInt(0),
    @enumFromInt(3),
    @enumFromInt(0xFFFFFFFF),
};

test "shouldExtend: a new display in Duplicate with the setting on extends" {
    try testing.expect(shouldExtend(true, 1, 2, .clone));
    try testing.expect(shouldExtend(true, 0, 1, .clone));
    try testing.expect(shouldExtend(true, 2, 4, .clone));
    try testing.expect(shouldExtend(true, 0, std.math.maxInt(u32), .clone));
}

test "shouldExtend: only Duplicate is switched" {
    for (all_topologies) |t| {
        try testing.expectEqual(t == .clone, shouldExtend(true, 1, 2, t));
    }
}

test "shouldExtend: never with the setting off" {
    for (all_topologies) |t| {
        try testing.expect(!shouldExtend(false, 1, 2, t));
        try testing.expect(!shouldExtend(false, 0, 5, t));
    }
}

test "shouldExtend: no new display means no action (Win+P Duplicate is kept)" {
    var previous: u32 = 0;
    while (previous <= 4) : (previous += 1) {
        var current: u32 = 0;
        while (current <= previous) : (current += 1) {
            for (all_topologies) |t| {
                try testing.expect(!shouldExtend(true, previous, current, t));
                try testing.expect(!shouldExtend(false, previous, current, t));
            }
        }
    }
    try testing.expect(!shouldExtend(true, std.math.maxInt(u32), std.math.maxInt(u32), .clone));
}

test "windowCenter" {
    try testing.expectEqual(Point{ .x = 50, .y = 40 }, windowCenter(.{ .left = 0, .top = 0, .right = 100, .bottom = 80 }));
    // Odd extents round toward left/top.
    try testing.expectEqual(Point{ .x = 1, .y = 1 }, windowCenter(.{ .left = 0, .top = 0, .right = 3, .bottom = 3 }));
    // Negative coordinates (a monitor left of / above the primary).
    try testing.expectEqual(Point{ .x = -960, .y = 540 }, windowCenter(.{ .left = -1920, .top = 0, .right = 0, .bottom = 1080 }));
    try testing.expectEqual(Point{ .x = -3, .y = -3 }, windowCenter(.{ .left = -5, .top = -5, .right = 0, .bottom = 0 }));
    // Does not overflow at the 32-bit limits.
    const big = windowCenter(.{ .left = std.math.minInt(i32), .top = 0, .right = std.math.maxInt(i32), .bottom = 0 });
    try testing.expectEqual(@as(i64, -1), big.x);
}

test "hitPoint falls back to the origin" {
    try testing.expectEqual(Point{ .x = 0, .y = 0 }, hitPoint(null));
    try testing.expectEqual(Point{ .x = 5, .y = 5 }, hitPoint(.{ .left = 0, .top = 0, .right = 10, .bottom = 10 }));
}

test "contains: left/top inclusive, right/bottom exclusive" {
    const r = Rect{ .left = 10, .top = 20, .right = 30, .bottom = 60 };
    try testing.expect(contains(r, .{ .x = 10, .y = 20 }));
    try testing.expect(contains(r, .{ .x = 29, .y = 59 }));
    try testing.expect(!contains(r, .{ .x = 30, .y = 59 }));
    try testing.expect(!contains(r, .{ .x = 29, .y = 60 }));
    try testing.expect(!contains(r, .{ .x = 9, .y = 20 }));
    try testing.expect(!contains(r, .{ .x = 10, .y = 19 }));
    // Empty and inverted rectangles contain nothing.
    try testing.expect(!contains(.{ .left = 5, .top = 5, .right = 5, .bottom = 9 }, .{ .x = 5, .y = 6 }));
    try testing.expect(!contains(.{ .left = 9, .top = 0, .right = 1, .bottom = 9 }, .{ .x = 5, .y = 5 }));
}

test "modeIndex" {
    try testing.expectEqual(@as(?usize, 0), modeIndex(0, 1));
    try testing.expectEqual(@as(?usize, 3), modeIndex(3, 4));
    try testing.expectEqual(@as(?usize, null), modeIndex(4, 4));
    try testing.expectEqual(@as(?usize, null), modeIndex(0, 0));
    try testing.expectEqual(@as(?usize, null), modeIndex(mode_idx_invalid, 10));
    try testing.expectEqual(@as(?usize, null), modeIndex(mode_idx_invalid, mode_idx_invalid));
}

test "desktopRect does not overflow" {
    const r = desktopRect(std.math.maxInt(i32), std.math.minInt(i32), std.math.maxInt(u32), 1);
    try testing.expectEqual(@as(i64, std.math.maxInt(i32)) + std.math.maxInt(u32), r.right);
    try testing.expectEqual(@as(i64, std.math.minInt(i32)) + 1, r.bottom);
}

test "pathRect" {
    const src = SourceMode{ .x = -1920, .y = 100, .width = 1920, .height = 1080 };
    // Active, no target mode: the source size.
    try testing.expectEqual(
        @as(?Rect, .{ .left = -1920, .top = 100, .right = 0, .bottom = 1180 }),
        pathRect(path_active, src, null),
    );
    // A target mode overrides the size, not the position.
    try testing.expectEqual(
        @as(?Rect, .{ .left = -1920, .top = 100, .right = -1920 + 1080, .bottom = 100 + 1920 }),
        pathRect(path_active, src, .{ .width = 1080, .height = 1920 }),
    );
    // Inactive (any other bits are ignored) or no source mode: skipped.
    try testing.expectEqual(@as(?Rect, null), pathRect(0, src, null));
    try testing.expectEqual(@as(?Rect, null), pathRect(0xFFFF_FFFE, src, null));
    try testing.expectEqual(@as(?Rect, null), pathRect(path_active, null, .{ .width = 1, .height = 1 }));
    try testing.expect(pathRect(0xFFFF_FFFF, src, null) != null);
}

const SelectCase = struct {
    name: []const u8,
    rects: []const ?Rect,
    point: Point,
    expected: usize,
};

fn R(l: i64, t: i64, r: i64, b: i64) ?Rect {
    return .{ .left = l, .top = t, .right = r, .bottom = b };
}

const select_cases = [_]SelectCase{
    .{ .name = "single monitor, inside", .rects = &.{R(0, 0, 1920, 1080)}, .point = .{ .x = 960, .y = 540 }, .expected = 0 },
    .{ .name = "two side by side, second", .rects = &.{ R(0, 0, 1920, 1080), R(1920, 0, 3840, 1080) }, .point = .{ .x = 2000, .y = 10 }, .expected = 1 },
    .{ .name = "shared edge belongs to the right monitor", .rects = &.{ R(0, 0, 1920, 1080), R(1920, 0, 3840, 1080) }, .point = .{ .x = 1920, .y = 10 }, .expected = 1 },
    .{ .name = "last column of the left monitor", .rects = &.{ R(0, 0, 1920, 1080), R(1920, 0, 3840, 1080) }, .point = .{ .x = 1919, .y = 10 }, .expected = 0 },
    .{ .name = "bottom edge belongs to the monitor below", .rects = &.{ R(0, 0, 1920, 1080), R(0, 1080, 1920, 2160) }, .point = .{ .x = 5, .y = 1080 }, .expected = 1 },
    .{ .name = "left monitor at negative x", .rects = &.{ R(0, 0, 1920, 1080), R(-1920, 0, 0, 1080) }, .point = .{ .x = -1, .y = 0 }, .expected = 1 },
    .{ .name = "negative x, left edge inclusive", .rects = &.{ R(0, 0, 1920, 1080), R(-1920, 0, 0, 1080) }, .point = .{ .x = -1920, .y = 0 }, .expected = 1 },
    .{ .name = "negative x, just outside", .rects = &.{ R(0, 0, 1920, 1080), R(-1920, 0, 0, 1080) }, .point = .{ .x = -1921, .y = 0 }, .expected = 0 },
    .{ .name = "monitor above at negative y", .rects = &.{ R(0, 0, 1920, 1080), R(0, -1080, 1920, 0) }, .point = .{ .x = 100, .y = -500 }, .expected = 1 },
    .{ .name = "portrait monitor beside landscape", .rects = &.{ R(0, 0, 1920, 1080), R(1920, -420, 3000, 1500) }, .point = .{ .x = 2500, .y = 1400 }, .expected = 1 },
    .{ .name = "overlap: first match wins", .rects = &.{ R(0, 0, 1000, 1000), R(500, 500, 1500, 1500) }, .point = .{ .x = 700, .y = 700 }, .expected = 0 },
    .{ .name = "overlap: second only outside the first", .rects = &.{ R(0, 0, 1000, 1000), R(500, 500, 1500, 1500) }, .point = .{ .x = 1200, .y = 1200 }, .expected = 1 },
    .{ .name = "overlap: duplicate rects", .rects = &.{ null, R(0, 0, 10, 10), R(0, 0, 10, 10) }, .point = .{ .x = 3, .y = 3 }, .expected = 1 },
    .{ .name = "skipped path never matches", .rects = &.{ null, R(0, 0, 100, 100) }, .point = .{ .x = 1, .y = 1 }, .expected = 1 },
    .{ .name = "no match falls back to 0", .rects = &.{ R(0, 0, 100, 100), R(100, 0, 200, 100) }, .point = .{ .x = 5000, .y = 5000 }, .expected = 0 },
    .{ .name = "no match falls back to 0 even when path 0 is skipped", .rects = &.{ null, R(100, 0, 200, 100) }, .point = .{ .x = -5, .y = -5 }, .expected = 0 },
    .{ .name = "all skipped", .rects = &.{ null, null }, .point = .{ .x = 0, .y = 0 }, .expected = 0 },
    .{ .name = "empty list", .rects = &.{}, .point = .{ .x = 0, .y = 0 }, .expected = 0 },
    .{ .name = "zero-sized monitor contains nothing", .rects = &.{ R(0, 0, 0, 0), R(0, 0, 10, 10) }, .point = .{ .x = 0, .y = 0 }, .expected = 1 },
    .{ .name = "three monitors, middle at origin", .rects = &.{ R(-1280, 0, 0, 1024), R(0, 0, 1920, 1080), R(1920, 0, 3840, 1080) }, .point = .{ .x = 3839, .y = 1079 }, .expected = 2 },
    .{ .name = "hit point origin (no foreground window)", .rects = &.{ R(-1920, 0, 0, 1080), R(0, 0, 1920, 1080) }, .point = origin, .expected = 1 },
};

test "selectPath table" {
    for (select_cases) |c| {
        testing.expectEqual(c.expected, selectPath(c.rects, c.point)) catch |e| {
            std.debug.print("case: {s}\n", .{c.name});
            return e;
        };
    }
}

/// The contract of `selectPath`, stated without its loop: a returned index
/// that is not the fallback names a rectangle that contains `p` and has no
/// earlier containing rectangle; the fallback 0 is returned only when nothing
/// contains `p` or the first match is path 0.
pub fn checkSelect(rects: []const ?Rect, p: Point) !void {
    const got = selectPath(rects, p);
    var first: ?usize = null;
    for (rects, 0..) |maybe, i| {
        const r = maybe orelse continue;
        const inside = p.x - r.left >= 0 and r.right - p.x > 0 and p.y - r.top >= 0 and r.bottom - p.y > 0;
        try testing.expectEqual(inside, contains(r, p));
        if (inside and first == null) first = i;
    }
    try testing.expectEqual(first orelse 0, got);
    if (rects.len != 0) try testing.expect(got < rects.len);
    if (first) |f| try testing.expect(contains(rects[f].?, p));
}

test "selectPath: seeded random layouts agree with the contract" {
    var prng = std.Random.DefaultPrng.init(0x5C2EE1);
    const rnd = prng.random();
    var buf: [6]?Rect = undefined;
    for (0..5000) |_| {
        const n = rnd.uintLessThan(usize, buf.len + 1);
        for (buf[0..n]) |*slot| {
            if (rnd.uintLessThan(u8, 5) == 0) {
                slot.* = null;
                continue;
            }
            // Small grid so that shared edges, overlaps and negative
            // coordinates are common.
            const l = rnd.intRangeAtMost(i64, -6, 6);
            const t = rnd.intRangeAtMost(i64, -6, 6);
            slot.* = .{ .left = l, .top = t, .right = l + rnd.intRangeAtMost(i64, -1, 8), .bottom = t + rnd.intRangeAtMost(i64, -1, 8) };
        }
        const p = Point{ .x = rnd.intRangeAtMost(i64, -8, 14), .y = rnd.intRangeAtMost(i64, -8, 14) };
        try checkSelect(buf[0..n], p);
    }
}

test "pathRect then selectPath: a rotated portrait monitor is hit by its target size" {
    // Source mode reports 1920x1080 at (1920, 0); the target's active size is
    // the physical 1080x1920, so a point at y = 1500 is on that monitor.
    const rects = [_]?Rect{
        pathRect(path_active, .{ .x = 0, .y = 0, .width = 1920, .height = 1080 }, null),
        pathRect(path_active, .{ .x = 1920, .y = 0, .width = 1920, .height = 1080 }, .{ .width = 1080, .height = 1920 }),
    };
    try testing.expectEqual(@as(usize, 1), selectPath(&rects, .{ .x = 2000, .y = 1500 }));
    try testing.expectEqual(@as(usize, 0), selectPath(&rects, .{ .x = 3000, .y = 100 }));
}

/// Decodes the fuzzer's bytes into a layout (5 bytes per monitor: a skip flag,
/// then left, top, width and height as signed bytes) followed by a hit point
/// (the last two bytes), then checks the contract of `selectPath`.
fn fuzzSelect(_: void, input: []const u8) anyerror!void {
    const body = if (input.len >= 2) input[0 .. input.len - 2] else input[0..0];
    var buf: [8]?Rect = undefined;
    var n: usize = 0;
    var i: usize = 0;
    while (i + 5 <= body.len and n < buf.len) : (i += 5) {
        if (body[i] & 1 == 1) {
            buf[n] = null;
        } else {
            const l: i64 = @as(i8, @bitCast(body[i + 1]));
            const t: i64 = @as(i8, @bitCast(body[i + 2]));
            buf[n] = .{ .left = l, .top = t, .right = l + @as(i8, @bitCast(body[i + 3])), .bottom = t + @as(i8, @bitCast(body[i + 4])) };
        }
        n += 1;
    }
    const p = Point{
        .x = if (input.len >= 2) @as(i8, @bitCast(input[input.len - 2])) else 0,
        .y = if (input.len >= 1) @as(i8, @bitCast(input[input.len - 1])) else 0,
    };
    try checkSelect(buf[0..n], p);
}

test "fuzz selectPath" {
    try testing.fuzz({}, fuzzSelect, .{});
}
