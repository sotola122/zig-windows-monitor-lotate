//! Conformance of `logic.zig` to the Lean 4 model.
//!
//! `formal/vectors/*.json` are written by `lake exe vectors` from the
//! definitions in `formal/Formal/` (the ones the theorems are about). Every
//! vector is replayed here against the Zig functions and must match exactly.
//! The files come in through the anonymous imports of `build.zig`.

const std = @import("std");
const logic = @import("logic.zig");

const testing = std.testing;
const Direction = logic.Direction;
const Point = logic.Point;
const Rect = logic.Rect;

fn parse(comptime T: type, bytes: []const u8) !std.json.Parsed(T) {
    return std.json.parseFromSlice(T, testing.allocator, bytes, .{ .ignore_unknown_fields = true });
}

fn rect(v: [4]i64) Rect {
    return .{ .left = v[0], .top = v[1], .right = v[2], .bottom = v[3] };
}

fn point(v: [2]i64) Point {
    return .{ .x = v[0], .y = v[1] };
}

fn optRect(v: ?[4]i64) ?Rect {
    return if (v) |r| rect(r) else null;
}

// ── orientation.json ───────────────────────────────────────────

const Next = struct { dir: Direction, from: u32, to: u32 };
const FromDc = struct { raw: u32, dmdo: u32 };
const ToDc = struct { dmdo: u32, raw: u32 };
const Step = struct { dir: Direction, raw: u32, next_raw: u32 };
const Swap = struct { from: u32, to: u32, swap: bool };
const Hotkey = struct { id: i32, dir: ?Direction };

const OrientationDoc = struct {
    next_orientation: []const Next,
    from_displayconfig: []const FromDc,
    to_displayconfig: []const ToDc,
    rotation_step: []const Step,
    swaps_dimensions: []const Swap,
    hotkey: []const Hotkey,
};

test "Lean vectors: orientation" {
    const parsed = try parse(OrientationDoc, @embedFile("vectors_orientation"));
    defer parsed.deinit();
    const doc = parsed.value;

    try testing.expect(doc.next_orientation.len >= 18);
    for (doc.next_orientation) |v| try testing.expectEqual(v.to, logic.nextOrientation(v.dir, v.from));

    try testing.expect(doc.from_displayconfig.len >= 9);
    for (doc.from_displayconfig) |v| try testing.expectEqual(v.dmdo, logic.fromDisplayConfig(v.raw));

    try testing.expect(doc.to_displayconfig.len >= 9);
    for (doc.to_displayconfig) |v| try testing.expectEqual(v.raw, logic.toDisplayConfig(v.dmdo));

    try testing.expect(doc.rotation_step.len >= 18);
    for (doc.rotation_step) |v| try testing.expectEqual(v.next_raw, logic.rotationStep(v.dir, v.raw));

    try testing.expect(doc.swaps_dimensions.len >= 81);
    for (doc.swaps_dimensions) |v| try testing.expectEqual(v.swap, logic.swapsDimensions(v.from, v.to));

    try testing.expect(doc.hotkey.len >= 8);
    for (doc.hotkey) |v| try testing.expectEqual(v.dir, logic.directionForHotkey(v.id));
}

// ── monitor.json ───────────────────────────────────────────────

const Center = struct { rect: [4]i64, center: [2]i64 };
const Hit = struct { rect: ?[4]i64, point: [2]i64 };
const Contains = struct { rect: [4]i64, point: [2]i64, result: bool };
const Desktop = struct { x: i32, y: i32, width: u32, height: u32, rect: [4]i64 };
const PathRect = struct { flags: u32, source: ?[4]i64, target: ?[2]u32, rect: ?[4]i64 };
const ModeIndex = struct { idx: u32, count: u32, result: ?usize };
const Select = struct { name: []const u8, rects: []const ?[4]i64, point: [2]i64, index: usize };

const MonitorDoc = struct {
    window_center: []const Center,
    hit_point: []const Hit,
    contains: []const Contains,
    desktop_rect: []const Desktop,
    path_rect: []const PathRect,
    mode_index: []const ModeIndex,
    select_path: []const Select,
};

test "Lean vectors: monitor geometry" {
    const parsed = try parse(MonitorDoc, @embedFile("vectors_monitor"));
    defer parsed.deinit();
    const doc = parsed.value;

    try testing.expect(doc.window_center.len >= 8);
    for (doc.window_center) |v| try testing.expectEqual(point(v.center), logic.windowCenter(rect(v.rect)));

    try testing.expect(doc.hit_point.len >= 9);
    for (doc.hit_point) |v| try testing.expectEqual(point(v.point), logic.hitPoint(optRect(v.rect)));

    try testing.expect(doc.contains.len >= 48);
    for (doc.contains) |v| try testing.expectEqual(v.result, logic.contains(rect(v.rect), point(v.point)));

    try testing.expect(doc.desktop_rect.len >= 5);
    for (doc.desktop_rect) |v| try testing.expectEqual(rect(v.rect), logic.desktopRect(v.x, v.y, v.width, v.height));

    try testing.expect(doc.mode_index.len >= 7);
    for (doc.mode_index) |v| try testing.expectEqual(v.result, logic.modeIndex(v.idx, v.count));
}

test "Lean vectors: pathRect" {
    const parsed = try parse(MonitorDoc, @embedFile("vectors_monitor"));
    defer parsed.deinit();

    try testing.expect(parsed.value.path_rect.len >= 36);
    for (parsed.value.path_rect) |v| {
        // `source` is [x, y, width, height], `target` is [width, height].
        const source: ?logic.SourceMode = if (v.source) |s| .{
            .x = @intCast(s[0]),
            .y = @intCast(s[1]),
            .width = @intCast(s[2]),
            .height = @intCast(s[3]),
        } else null;
        const target: ?logic.Size = if (v.target) |t| .{ .width = t[0], .height = t[1] } else null;
        try testing.expectEqual(optRect(v.rect), logic.pathRect(v.flags, source, target));
    }
}

test "Lean vectors: selectPath" {
    const parsed = try parse(MonitorDoc, @embedFile("vectors_monitor"));
    defer parsed.deinit();
    const cases = parsed.value.select_path;

    // 22 hand-picked layouts and 400 generated ones.
    try testing.expect(cases.len >= 422);
    var hits: usize = 0;
    var misses: usize = 0;
    var later: usize = 0;
    for (cases) |c| {
        var rects: [16]?Rect = undefined;
        try testing.expect(c.rects.len <= rects.len);
        for (c.rects, 0..) |r, i| rects[i] = optRect(r);
        const p = point(c.point);
        if (c.index != 0) later += 1;
        testing.expectEqual(c.index, logic.selectPath(rects[0..c.rects.len], p)) catch |e| {
            std.debug.print("vector: {s}\n", .{c.name});
            return e;
        };
        for (rects[0..c.rects.len]) |maybe| {
            if (maybe) |r| {
                if (logic.contains(r, p)) {
                    hits += 1;
                    break;
                }
            }
        } else misses += 1;
    }
    // The generated layouts exercise the match, the fallback and matches after path 0.
    try testing.expect(hits >= 60);
    try testing.expect(misses >= 60);
    try testing.expect(later >= 30);
}
