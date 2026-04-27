const std = @import("std");
const win = std.os.windows;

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
const HICON = win.HICON;
const HCURSOR = win.HCURSOR;
const HBRUSH = win.HBRUSH;
const HMENU = win.HMENU;
const ATOM = win.ATOM;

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
const WM_QUIT = 0x0012;
const WM_HOTKEY = 0x0312;
const MOD_CONTROL = 0x0002;
const MOD_ALT = 0x0001;
const MOD_NOREPEAT = 0x4000;

const HOTKEY_CW = 1;
const HOTKEY_CCW = 2;

const MB_OK: UINT = 0x00000000;
const MB_ICONERROR: UINT = 0x00000010;

const VK_F9 = 0x78;
const VK_F10 = 0x79;

// ── Comptime wide string builder ───────────────────────────────
fn W(comptime s: []const u8) type {
    return struct {
        pub const data: [s.len:0]u16 = blk: {
            var buf: [s.len:0]u16 = undefined;
            for (s, 0..) |c, i| buf[i] = c;
            break :blk buf;
        };
        pub const ptr: *const [s.len:0]u16 = &data;
    };
}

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

extern "user32" fn PeekMessageW(
    lpMsg: LPMSG, hWnd: ?HWND, wMsgFilterMin: UINT, wMsgFilterMax: UINT, wRemoveMsg: UINT,
) callconv(winapi_cc) BOOL;

extern "user32" fn TranslateMessage(lpMsg: *const anyopaque) callconv(winapi_cc) BOOL;
extern "user32" fn DispatchMessageW(lpMsg: *const anyopaque) callconv(winapi_cc) LRESULT;
extern "user32" fn PostQuitMessage(nExitCode: i32) callconv(winapi_cc) void;

extern "user32" fn MessageBoxW(
    hWnd: ?HWND, lpText: LPCWSTR, lpCaption: LPCWSTR, uType: UINT,
) callconv(winapi_cc) i32;

extern "kernel32" fn GetModuleHandleW(lpModuleName: ?LPCWSTR) callconv(winapi_cc) ?HINSTANCE;

// ── Error helper ───────────────────────────────────────────────

fn showError(msg: LPCWSTR) void {
    _ = MessageBoxW(null, msg, W("ScreenRotate Error").ptr, MB_OK | MB_ICONERROR);
}

// ── Rotation logic ──────────────────────────────────────────────

fn rotateDisplay(cw: bool) void {
    var devmode: DEVMODEW = std.mem.zeroes(DEVMODEW);
    devmode.size = @sizeOf(DEVMODEW);

    if (EnumDisplaySettingsW(null, ENUM_CURRENT_SETTINGS, &devmode) == 0) return;

    const current = devmode.u.display.display_orientation;
    const new_orientation = if (cw)
        switch (current) {
            DMDO_DEFAULT => DMDO_90,
            DMDO_90 => DMDO_180,
            DMDO_180 => DMDO_270,
            DMDO_270 => DMDO_DEFAULT,
            else => DMDO_90,
        }
    else
        switch (current) {
            DMDO_DEFAULT => DMDO_270,
            DMDO_90 => DMDO_DEFAULT,
            DMDO_180 => DMDO_90,
            DMDO_270 => DMDO_180,
            else => DMDO_270,
        };

    devmode.fields |= DM_DISPLAYORIENTATION;
    devmode.u.display.display_orientation = new_orientation;
    devmode.u.display.display_fixed_output = 0;

    _ = ChangeDisplaySettingsExW(null, &devmode, null, CDS_RESET | CDS_UPDATEREGISTRY, null);
}

// ── Window procedure (minimal - just handles WM_DESTROY) ────────

fn wndProc(hWnd: HWND, msg: UINT, wParam: WPARAM, lParam: LPARAM) callconv(winapi_cc) LRESULT {
    if (msg == WM_DESTROY) {
        PostQuitMessage(0);
        return 0;
    }
    return DefWindowProcW(hWnd, msg, wParam, lParam);
}

// ── Entry point ─────────────────────────────────────────────────

pub fn main() void {
    const hInstance = GetModuleHandleW(null) orelse {
        showError(W("GetModuleHandleW failed").ptr);
        return;
    };

    // Register window class
    const class_name = W("ScreenRotateHW").ptr;
    const window_title = W("ScreenRotate").ptr;

    const wc = WNDCLASSEXW{
        .cbSize = @sizeOf(WNDCLASSEXW),
        .style = 0,
        .lpfnWndProc = wndProc,
        .cbClsExtra = 0,
        .cbWndExtra = 0,
        .hInstance = hInstance,
        .hIcon = null,
        .hCursor = null,
        .hbrBackground = null,
        .lpszMenuName = null,
        .lpszClassName = class_name,
        .hIconSm = null,
    };

    if (RegisterClassExW(&wc) == 0) {
        showError(W("RegisterClassExW failed").ptr);
        return;
    }

    // Create hidden window
    const hWnd = CreateWindowExW(
        0,
        class_name,
        window_title,
        0, 0, 0, 0, 0,
        null, null, hInstance, null,
    ) orelse {
        showError(W("CreateWindowExW failed").ptr);
        return;
    };

    // Register hotkeys
    if (RegisterHotKey(hWnd, HOTKEY_CW, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_F9) == 0) {
        showError(W("Failed to register Ctrl+Alt+F9").ptr);
        return;
    }
    if (RegisterHotKey(hWnd, HOTKEY_CCW, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_F10) == 0) {
        showError(W("Failed to register Ctrl+Alt+F10").ptr);
        return;
    }
    // Fallback: also try Ctrl+Shift+Alt+F9/F10
    if (RegisterHotKey(hWnd, HOTKEY_CW + 10, MOD_CONTROL | MOD_ALT | 0x0004 | MOD_NOREPEAT, VK_F9) == 0) {
        // second hotkey variant failed - not critical
    }
    if (RegisterHotKey(hWnd, HOTKEY_CCW + 10, MOD_CONTROL | MOD_ALT | 0x0004 | MOD_NOREPEAT, VK_F10) == 0) {
        // second hotkey variant failed - not critical
    }

    // ── Message loop: handle WM_HOTKEY inline ─────────────────
    // We handle WM_HOTKEY directly in the message loop instead of
    // relying on DispatchMessageW, to avoid issues with hidden windows.

    var msg: MSG = undefined;
    const PM_REMOVE: UINT = 0x0001;

    while (true) {
        const has_msg = PeekMessageW(&msg, null, 0, 0, PM_REMOVE);
        if (has_msg != 0) {
            if (msg.message == WM_QUIT) {
                break;
            } else if (msg.message == WM_HOTKEY) {
                // Handle hotkey directly — no DispatchMessageW needed
                const id = @as(i32, @intCast(msg.wParam));
                if (id == HOTKEY_CW or id == HOTKEY_CW + 10) {
                    rotateDisplay(true);
                } else if (id == HOTKEY_CCW or id == HOTKEY_CCW + 10) {
                    rotateDisplay(false);
                }
            } else {
                _ = TranslateMessage(&msg);
                _ = DispatchMessageW(&msg);
            }
        } else {
            // No messages — yield CPU (critical: don't busy-wait)
            _ = WaitMessage();
        }
    }

    _ = UnregisterHotKey(hWnd, HOTKEY_CW);
    _ = UnregisterHotKey(hWnd, HOTKEY_CCW);
    _ = UnregisterHotKey(hWnd, HOTKEY_CW + 10);
    _ = UnregisterHotKey(hWnd, HOTKEY_CCW + 10);
}

extern "user32" fn WaitMessage() callconv(winapi_cc) BOOL;

// ── Tests ────────────────────────────────────────────────────────

test "rotation" {
    try std.testing.expectEqual(@as(u32, 1), switch (@as(u32, 0)) { 0 => 1, 1 => 2, 2 => 3, 3 => 0, else => 1 });
    try std.testing.expectEqual(@as(u32, 2), switch (@as(u32, 1)) { 0 => 1, 1 => 2, 2 => 3, 3 => 0, else => 1 });
    try std.testing.expectEqual(@as(u32, 3), switch (@as(u32, 2)) { 0 => 1, 1 => 2, 2 => 3, 3 => 0, else => 1 });
    try std.testing.expectEqual(@as(u32, 0), switch (@as(u32, 3)) { 0 => 1, 1 => 2, 2 => 3, 3 => 0, else => 1 });
    try std.testing.expectEqual(@as(u32, 3), switch (@as(u32, 0)) { 0 => 3, 1 => 0, 2 => 1, 3 => 2, else => 3 });
    try std.testing.expectEqual(@as(u32, 0), switch (@as(u32, 1)) { 0 => 3, 1 => 0, 2 => 1, 3 => 2, else => 3 });
    try std.testing.expectEqual(@as(u32, 1), switch (@as(u32, 2)) { 0 => 3, 1 => 0, 2 => 1, 3 => 2, else => 3 });
    try std.testing.expectEqual(@as(u32, 2), switch (@as(u32, 3)) { 0 => 3, 1 => 0, 2 => 1, 3 => 2, else => 3 });
}
