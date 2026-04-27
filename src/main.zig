const std = @import("std");
const win = std.os.windows;
const builtin = @import("builtin");

const winapi_cc = std.builtin.CallingConvention.winapi;

// ── Windows types ──────────────────────────────────────────────
const DWORD = win.DWORD;
const LONG = win.LONG;
const BOOL = win.BOOL;
const HWND = win.HWND;
const HINSTANCE = win.HINSTANCE;
const LPVOID = win.LPVOID;
const LPCWSTR = [*:0]const u16;
const WCHAR = u16;
const WORD = u16;
const SHORT = i16;
const UINT = win.UINT;
const WPARAM = win.WPARAM;
const LPARAM = win.LPARAM;
const LRESULT = win.LRESULT;
const ATOM = win.ATOM;
const HICON = win.HICON;
const HCURSOR = win.HCURSOR;
const HBRUSH = win.HBRUSH;
const HMENU = win.HMENU;
const LPMSG = *MSG;

const WNDPROC = *const fn (HWND, UINT, WPARAM, LPARAM) callconv(winapi_cc) LRESULT;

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
const ENUM_CURRENT_SETTINGS: DWORD = 0xFFFFFFFF;

const WM_DESTROY = 0x0002;
const WM_HOTKEY = 0x0312;
const MOD_CONTROL = 0x0002;
const MOD_ALT = 0x0001;
const MOD_NOREPEAT = 0x4000;
const WM_APP: UINT = 0x8000;
const WM_TRAYICON = WM_APP + 1;

const HOTKEY_ROTATE_CW = 1;
const HOTKEY_ROTATE_CCW = 2;
const HOTKEY_ROTATE_RESET = 3;

// ── Structs ─────────────────────────────────────────────────────
const POINTL = extern struct { x: LONG, y: LONG };

const DevModeUnion = extern union {
    printer: extern struct {
        orientation: SHORT, paper_size: SHORT, paper_length: SHORT,
        paper_width: SHORT, scale: SHORT, copies: SHORT,
        default_source: SHORT, print_quality: SHORT,
    },
    display: extern struct {
        position: POINTL, display_orientation: DWORD, display_fixed_output: DWORD,
    },
};

const DEVMODEW = extern struct {
    device_name: [CCHDEVICENAME]WCHAR,
    spec_version: WORD, driver_version: WORD, size: WORD, driver_extra: WORD,
    fields: DWORD, u: DevModeUnion,
    color: SHORT, duplex: SHORT, y_resolution: SHORT, tt_option: SHORT, collate: SHORT,
    form_name: [CCHFORMNAME]WCHAR, log_pixels: WORD, bits_per_pel: DWORD,
    pels_width: DWORD, pels_height: DWORD, display_flags: DWORD,
    display_frequency: DWORD, icm_method: DWORD, icm_intent: DWORD,
    media_type: DWORD, dither_type: DWORD, reserved1: DWORD, reserved2: DWORD,
    panning_width: DWORD, panning_height: DWORD,
};

const WNDCLASSEXW = extern struct {
    cbSize: UINT, style: UINT, lpfnWndProc: WNDPROC,
    cbClsExtra: i32, cbWndExtra: i32, hInstance: HINSTANCE,
    hIcon: ?HICON, hCursor: ?HCURSOR, hbrBackground: ?HBRUSH,
    lpszMenuName: ?LPCWSTR, lpszClassName: LPCWSTR, hIconSm: ?HICON,
};

const DISPLAY_DEVICEW = extern struct {
    cb: DWORD, device_name: [32]WCHAR, device_string: [128]WCHAR,
    state_flags: DWORD, device_id: [128]WCHAR, device_key: [128]WCHAR,
};

// ── MSG struct ──────────────────────────────────────────────────
const MSG = extern struct {
    hwnd: HWND,
    message: UINT,
    wParam: WPARAM,
    lParam: LPARAM,
    time: DWORD,
    pt: extern struct { x: LONG, y: LONG },
    lPrivate: DWORD,
};

// ── Extern functions ────────────────────────────────────────────
extern "user32" fn ChangeDisplaySettingsExW(
    lpszDeviceName: ?LPCWSTR, lpDevMode: ?*DEVMODEW,
    hwnd: ?HWND, dwFlags: DWORD, lParam: ?LPVOID,
) callconv(winapi_cc) LONG;

extern "user32" fn EnumDisplaySettingsW(
    lpszDeviceName: ?LPCWSTR, iModeNum: DWORD, lpDevMode: *DEVMODEW,
) callconv(winapi_cc) BOOL;

extern "user32" fn RegisterHotKey(
    hWnd: ?HWND, id: i32, fsModifiers: UINT, vk: UINT,
) callconv(winapi_cc) BOOL;

extern "user32" fn UnregisterHotKey(hWnd: ?HWND, id: i32) callconv(winapi_cc) BOOL;

extern "user32" fn CreateWindowExW(
    dwExStyle: DWORD, lpClassName: LPCWSTR, lpWindowName: LPCWSTR,
    dwStyle: DWORD, x: i32, y: i32, nWidth: i32, nHeight: i32,
    hWndParent: ?HWND, hMenu: ?HMENU, hInstance: ?HINSTANCE, lpParam: ?LPVOID,
) callconv(winapi_cc) ?HWND;

extern "user32" fn DefWindowProcW(
    hWnd: HWND, msg: UINT, wParam: WPARAM, lParam: LPARAM,
) callconv(winapi_cc) LRESULT;

extern "user32" fn RegisterClassExW(lpWndClass: *const WNDCLASSEXW) callconv(winapi_cc) ATOM;

extern "user32" fn GetMessageW(
    lpMsg: LPMSG, hWnd: ?HWND, wMsgFilterMin: UINT, wMsgFilterMax: UINT,
) callconv(winapi_cc) BOOL;

extern "user32" fn TranslateMessage(lpMsg: *const anyopaque) callconv(winapi_cc) BOOL;
extern "user32" fn DispatchMessageW(lpMsg: *const anyopaque) callconv(winapi_cc) LRESULT;
extern "user32" fn PostQuitMessage(nExitCode: i32) callconv(winapi_cc) void;

extern "user32" fn LoadIconW(hInstance: ?HINSTANCE, lpIconName: LPCWSTR) callconv(winapi_cc) ?HICON;
extern "user32" fn LoadCursorW(hInstance: ?HINSTANCE, lpCursorName: LPCWSTR) callconv(winapi_cc) ?HCURSOR;
extern "user32" fn Shell_NotifyIconW(dwMessage: DWORD, lpData: *[1]u8) callconv(winapi_cc) BOOL;
extern "kernel32" fn GetModuleHandleW(lpModuleName: ?LPCWSTR) callconv(winapi_cc) ?HINSTANCE;

// ── Helpers ─────────────────────────────────────────────────────

/// Convert an ASCII string literal to a null-terminated UTF-16 wide string at comptime.
fn w(comptime s: []const u8) *const [s.len:0]u16 {
    var buf: [s.len:0]u16 = undefined;
    for (s, 0..) |c, i| buf[i] = c;
    return &buf;
}

/// MAKEINTRESOURCE-style: cast an integer to LPCWSTR for resource IDs.
fn MAKEINTRESOURCE(id: usize) LPCWSTR {
    return @as(LPCWSTR, @ptrFromInt(id & 0xFFFF));
}

// ── Rotation logic ──────────────────────────────────────────────

fn getNextOrientationCW(current: DWORD) DWORD {
    return switch (current) {
        DMDO_DEFAULT => DMDO_90,
        DMDO_90 => DMDO_180,
        DMDO_180 => DMDO_270,
        DMDO_270 => DMDO_DEFAULT,
        else => DMDO_90,
    };
}

fn getNextOrientationCCW(current: DWORD) DWORD {
    return switch (current) {
        DMDO_DEFAULT => DMDO_270,
        DMDO_90 => DMDO_DEFAULT,
        DMDO_180 => DMDO_90,
        DMDO_270 => DMDO_180,
        else => DMDO_270,
    };
}

fn rotateDisplay(cw: bool) void {
    var devmode: DEVMODEW = std.mem.zeroes(DEVMODEW);
    devmode.size = @sizeOf(DEVMODEW);

    if (EnumDisplaySettingsW(null, ENUM_CURRENT_SETTINGS, &devmode) == 0) return;

    const current = devmode.u.display.display_orientation;
    const new_orientation = if (cw) getNextOrientationCW(current) else getNextOrientationCCW(current);

    devmode.fields |= DM_DISPLAYORIENTATION;
    devmode.u.display.display_orientation = new_orientation;
    devmode.u.display.display_fixed_output = 0;

    _ = ChangeDisplaySettingsExW(null, &devmode, null, CDS_RESET | CDS_UPDATEREGISTRY, null);
}

// ── Window procedure ────────────────────────────────────────────

fn wndProc(hWnd: HWND, msg: UINT, wParam: WPARAM, lParam: LPARAM) callconv(winapi_cc) LRESULT {
    switch (msg) {
        WM_HOTKEY => {
            const id = @as(i32, @intCast(wParam));
            switch (id) {
                HOTKEY_ROTATE_CW => rotateDisplay(true),
                HOTKEY_ROTATE_CCW => rotateDisplay(false),
                HOTKEY_ROTATE_RESET => rotateDisplay(true),
                else => {},
            }
            return 0;
        },
        WM_DESTROY => {
            PostQuitMessage(0);
            return 0;
        },
        else => return DefWindowProcW(hWnd, msg, wParam, lParam),
    }
}

// ── Entry point ─────────────────────────────────────────────────

pub fn main() void {
    const hInstance = GetModuleHandleW(null) orelse return;

    const class_name = w("ScreenRotateHiddenWindow");

    const icon = LoadIconW(null, MAKEINTRESOURCE(32512)) orelse return;
    const cursor = LoadCursorW(null, MAKEINTRESOURCE(32512)) orelse return;

    const wc = WNDCLASSEXW{
        .cbSize = @sizeOf(WNDCLASSEXW),
        .style = 0,
        .lpfnWndProc = wndProc,
        .cbClsExtra = 0,
        .cbWndExtra = 0,
        .hInstance = hInstance,
        .hIcon = icon,
        .hCursor = cursor,
        .hbrBackground = null,
        .lpszMenuName = null,
        .lpszClassName = class_name,
        .hIconSm = null,
    };

    if (RegisterClassExW(&wc) == 0) return;

    // Create hidden window
    const hWnd = CreateWindowExW(
        0,
        class_name,
        w("ScreenRotate"),
        0, // no window style — hidden
        0, 0, 0, 0,
        null, null, hInstance, null,
    ) orelse return;

    // Register hotkeys: Ctrl+Alt+Left/Right/Up
    _ = RegisterHotKey(hWnd, HOTKEY_ROTATE_CW, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, 0x27); // VK_RIGHT
    _ = RegisterHotKey(hWnd, HOTKEY_ROTATE_CCW, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, 0x25); // VK_LEFT
    _ = RegisterHotKey(hWnd, HOTKEY_ROTATE_RESET, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, 0x26); // VK_UP

    // Message loop
    var msg: MSG = undefined;
    while (GetMessageW(&msg, null, 0, 0) != 0) {
        _ = TranslateMessage(&msg);
        _ = DispatchMessageW(&msg);
    }

    // Cleanup
    _ = UnregisterHotKey(hWnd, HOTKEY_ROTATE_CW);
    _ = UnregisterHotKey(hWnd, HOTKEY_ROTATE_CCW);
    _ = UnregisterHotKey(hWnd, HOTKEY_ROTATE_RESET);
}

// ── Tests ────────────────────────────────────────────────────────

test "getNextOrientationCW" {
    try std.testing.expectEqual(DMDO_90, getNextOrientationCW(DMDO_DEFAULT));
    try std.testing.expectEqual(DMDO_180, getNextOrientationCW(DMDO_90));
    try std.testing.expectEqual(DMDO_270, getNextOrientationCW(DMDO_180));
    try std.testing.expectEqual(DMDO_DEFAULT, getNextOrientationCW(DMDO_270));
}

test "getNextOrientationCCW" {
    try std.testing.expectEqual(DMDO_270, getNextOrientationCCW(DMDO_DEFAULT));
    try std.testing.expectEqual(DMDO_DEFAULT, getNextOrientationCCW(DMDO_90));
    try std.testing.expectEqual(DMDO_90, getNextOrientationCCW(DMDO_180));
    try std.testing.expectEqual(DMDO_180, getNextOrientationCCW(DMDO_270));
}
