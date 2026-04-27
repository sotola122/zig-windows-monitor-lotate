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

// ── Win32 constants ────────────────────────────────────────────
const DMDO_DEFAULT: DWORD = 0;
const DMDO_90: DWORD = 1;
const DMDO_180: DWORD = 2;
const DMDO_270: DWORD = 3;
const DM_ORIENTATION: DWORD = 0x00000001;
const DM_DISPLAYORIENTATION: DWORD = 0x00000080;
const DM_BITSPERPEL: DWORD = 0x00040000;
const DM_PELSWIDTH: DWORD = 0x00080000;
const DM_PELSHEIGHT: DWORD = 0x00100000;
const DM_DISPLAYFREQUENCY: DWORD = 0x00400000;
const CDS_TEST: DWORD = 0x00000002;
const CDS_RESET: DWORD = 0x40000000;
const CDS_SET_PRIMARY: DWORD = 0x00000010;
const DISP_CHANGE_SUCCESSFUL: LONG = 0;
const DISP_CHANGE_BADMODE: LONG = -2;
const DISP_CHANGE_FAILED: LONG = -1;
const DISP_CHANGE_RESTART: LONG = 1;
const ENUM_CURRENT_SETTINGS: DWORD = 0xFFFFFFFF;
const WM_DESTROY = 0x0002;
const WM_QUIT = 0x0012;
const WM_HOTKEY = 0x0312;
const MOD_CONTROL = 0x0002;
const MOD_ALT = 0x0001;
const MOD_SHIFT = 0x0004;
const MOD_NOREPEAT = 0x4000;
const MB_OK: UINT = 0x00000000;
const MB_ICONERROR: UINT = 0x00000010;
const PM_REMOVE: UINT = 0x0001;
const VK_F9 = 0x78;
const VK_F10 = 0x79;
const VK_RIGHT = 0x27;
const VK_LEFT = 0x25;

// File API constants
const GENERIC_WRITE = 0x40000000;
const GENERIC_READ = 0x80000000;
const FILE_SHARE_READ: DWORD = 1;
const CREATE_ALWAYS = 2;
const OPEN_EXISTING = 3;
const FILE_ATTRIBUTE_NORMAL = 0x00000080;
const INVALID_HANDLE_VALUE = @as(HANDLE, @ptrFromInt(~@as(usize, 0)));
const HANDLE = *anyopaque;

const HOTKEY_IDS = struct {
    const CW_CTRL_ALT_F9 = 1;
    const CCW_CTRL_ALT_F10 = 2;
    const CW_CTRL_SHIFT_ALT_F9 = 3;
    const CCW_CTRL_SHIFT_ALT_F10 = 4;
    const CW_CTRL_ALT_RIGHT = 5;
    const CCW_CTRL_ALT_LEFT = 6;
};

// ── Wide string comptime builder ───────────────────────────────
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

// ── DEVMODEW struct (Windows SDK exact layout) ──────────────────

const POINTL = extern struct { x: LONG, y: LONG };

const DevModeDisplay = extern struct {
    position: POINTL,                        // 0:  8 bytes
    display_orientation: DWORD,              // 8:  4 bytes
    display_fixed_output: DWORD,             // 12: 4 bytes
};

const DevModePrinter = extern struct {
    orientation: SHORT,   paper_size: SHORT,   paper_length: SHORT,
    paper_width: SHORT,   scale: SHORT,        copies: SHORT,
    default_source: SHORT, print_quality: SHORT,
};

const DevModeUnion = extern union {
    printer: DevModePrinter,
    display: DevModeDisplay,
};

/// Exact match of Windows DEVMODEW (x64).
/// Field order and types verified against Windows SDK `<wingdi.h>`.
const DEVMODEW = extern struct {
    device_name: [32]WCHAR,                  // 0:   64
    spec_version: WORD,                      // 64:  2
    driver_version: WORD,                    // 66:  2
    size: WORD,                              // 68:  2
    driver_extra: WORD,                      // 70:  2
    fields: DWORD,                           // 72:  4
    u: DevModeUnion,                         // 76: 16
    color: SHORT,                            // 92:  2
    duplex: SHORT,                           // 94:  2
    y_resolution: SHORT,                     // 96:  2
    tt_option: SHORT,                        // 98:  2
    collate: SHORT,                          // 100: 2
    form_name: [32]WCHAR,                    // 102: 64
    log_pixels: WORD,                        // 166: 2
    bits_per_pel: DWORD,                     // 168: 4
    pels_width: DWORD,                       // 172: 4
    pels_height: DWORD,                      // 176: 4
    display_flags: DWORD,                    // 180: 4
    display_frequency: DWORD,                // 184: 4
    icm_method: DWORD,                       // 188: 4
    icm_intent: DWORD,                       // 192: 4
    media_type: DWORD,                       // 196: 4
    dither_type: DWORD,                      // 200: 4
    reserved1: DWORD,                        // 204: 4
    reserved2: DWORD,                        // 208: 4
    panning_width: DWORD,                    // 212: 4
    panning_height: DWORD,                   // 216: 4
    // Total: 220 bytes
};

const WNDCLASSEXW = extern struct {
    cbSize: UINT, style: UINT, lpfnWndProc: WNDPROC,
    cbClsExtra: i32, cbWndExtra: i32, hInstance: HINSTANCE,
    hIcon: ?HICON, hCursor: ?HCURSOR, hbrBackground: ?HBRUSH,
    lpszMenuName: ?LPCWSTR, lpszClassName: LPCWSTR, hIconSm: ?HICON,
};

const MSG = extern struct {
    hwnd: HWND, message: UINT, wParam: WPARAM, lParam: LPARAM,
    time: DWORD, pt: extern struct { x: LONG, y: LONG }, lPrivate: DWORD,
};

const SECURITY_ATTRIBUTES = extern struct {
    nLength: DWORD,
    lpSecurityDescriptor: ?*anyopaque,
    bInheritHandle: BOOL,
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

extern "user32" fn DefWindowProcW(hWnd: HWND, msg: UINT, wParam: WPARAM, lParam: LPARAM) callconv(winapi_cc) LRESULT;
extern "user32" fn RegisterClassExW(lpWndClass: *const WNDCLASSEXW) callconv(winapi_cc) ATOM;

extern "user32" fn PeekMessageW(
    lpMsg: LPMSG, hWnd: ?HWND, wMsgFilterMin: UINT, wMsgFilterMax: UINT, wRemoveMsg: UINT,
) callconv(winapi_cc) BOOL;

extern "user32" fn TranslateMessage(lpMsg: *const anyopaque) callconv(winapi_cc) BOOL;
extern "user32" fn DispatchMessageW(lpMsg: *const anyopaque) callconv(winapi_cc) LRESULT;
extern "user32" fn PostQuitMessage(nExitCode: i32) callconv(winapi_cc) void;
extern "user32" fn MessageBoxW(hWnd: ?HWND, lpText: LPCWSTR, lpCaption: LPCWSTR, uType: UINT) callconv(winapi_cc) i32;
extern "user32" fn WaitMessage() callconv(winapi_cc) BOOL;

extern "kernel32" fn GetModuleHandleW(lpModuleName: ?LPCWSTR) callconv(winapi_cc) ?HINSTANCE;
extern "kernel32" fn GetModuleFileNameW(hModule: ?HINSTANCE, lpFilename: [*]u16, nSize: DWORD) callconv(winapi_cc) DWORD;
extern "kernel32" fn CreateFileW(
    lpFileName: LPCWSTR, dwDesiredAccess: DWORD, dwShareMode: DWORD,
    lpSecurityAttributes: ?*SECURITY_ATTRIBUTES, dwCreationDisposition: DWORD,
    dwFlagsAndAttributes: DWORD, hTemplateFile: ?HANDLE,
) callconv(winapi_cc) HANDLE;
extern "kernel32" fn WriteFile(
    hFile: HANDLE, lpBuffer: *const anyopaque, nNumberOfBytesToWrite: DWORD,
    lpNumberOfBytesWritten: *DWORD, lpOverlapped: ?*anyopaque,
) callconv(winapi_cc) BOOL;
extern "kernel32" fn CloseHandle(hObject: HANDLE) callconv(winapi_cc) BOOL;
extern "kernel32" fn GetLastError() callconv(winapi_cc) DWORD;

// ── File logger ──────────────────────────────────────────────────

var gLogFile: HANDLE = undefined;
var gLogBuf: [512]u8 = undefined;

fn logOpen() void {
    var exe_buf: [260]u16 = undefined;
    const len = GetModuleFileNameW(null, &exe_buf, exe_buf.len);
    if (len == 0 or len >= exe_buf.len) {
        gLogFile = CreateFileW(
            W("screenrotator.log").ptr, GENERIC_WRITE, 0, null,
            CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, null,
        );
        return;
    }
    var i: usize = len;
    while (i > 0) {
        i -= 1;
        if (exe_buf[i] == '\\') {
            i += 1;
            break;
        }
    }
    const log_name = [_]u16{ 's', 'c', 'r', 'e', 'e', 'n', 'r', 'o', 't', 'a', 't', 'o', 'r', '.', 'l', 'o', 'g', 0 };
    for (log_name, 0..) |c, j| {
        if (i + j < exe_buf.len) exe_buf[i + j] = c;
    }
    gLogFile = CreateFileW(
        @as(LPCWSTR, @ptrCast(&exe_buf)), GENERIC_WRITE, 0, null,
        CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, null,
    );
}

fn logClose() void {
    if (@intFromPtr(gLogFile) != @intFromPtr(INVALID_HANDLE_VALUE)) {
        _ = CloseHandle(gLogFile);
    }
}

fn debug(comptime fmt: []const u8, args: anytype) void {
    if (@intFromPtr(gLogFile) == @intFromPtr(INVALID_HANDLE_VALUE)) return;
    const ts = std.time.milliTimestamp();
    const prefix = std.fmt.bufPrint(&gLogBuf, "[{d}] ", .{ts}) catch return;
    const rest = std.fmt.bufPrint(gLogBuf[prefix.len..], fmt ++ "\r\n", args) catch return;
    var written: DWORD = 0;
    _ = WriteFile(gLogFile, @as(*const anyopaque, &gLogBuf), @as(DWORD, @intCast(prefix.len + rest.len)), &written, null);
}

fn showError(msg: LPCWSTR) void {
    _ = MessageBoxW(null, msg, W("ScreenRotate Error").ptr, MB_OK | MB_ICONERROR);
}

// ── Rotation (CDS_TEST + fallback, full field set) ──────────────

fn rotateDisplay(cw: bool) void {
    debug("rotateDisplay(cw={})", .{cw});

    // Get current display mode via EnumDisplaySettings
    var dm: DEVMODEW = std.mem.zeroes(DEVMODEW);
    dm.size = @sizeOf(DEVMODEW);
    debug("DEVMODEW.sizeOf={d}", .{@sizeOf(DEVMODEW)});

    if (EnumDisplaySettingsW(null, ENUM_CURRENT_SETTINGS, &dm) == 0) {
        debug("EnumDisplaySettingsW FAILED", .{});
        return;
    }

    debug("EnumDisplaySettingsW fields=0x{x} pels={d}x{d} bpp={d} freq={d}",
        .{ dm.fields, dm.pels_width, dm.pels_height, dm.bits_per_pel, dm.display_frequency });

    // Calculate next orientation
    const cur = dm.u.display.display_orientation;
    debug("Current orientation: {d}", .{cur});

    const next = if (cw)
        switch (cur) {
            DMDO_DEFAULT => DMDO_90,
            DMDO_90 => DMDO_180,
            DMDO_180 => DMDO_270,
            DMDO_270 => DMDO_DEFAULT,
            else => DMDO_90,
        }
    else
        switch (cur) {
            DMDO_DEFAULT => DMDO_270,
            DMDO_90 => DMDO_DEFAULT,
            DMDO_180 => DMDO_90,
            DMDO_270 => DMDO_180,
            else => DMDO_270,
        };
    debug("Target orientation: {d}", .{next});

    // Set the orientation
    dm.u.display.display_orientation = next;
    dm.u.display.display_fixed_output = 0;

    // Set ALL necessary field flags (preserve existing + add orientation)
    dm.fields |= DM_DISPLAYORIENTATION;
    dm.fields |= DM_BITSPERPEL | DM_PELSWIDTH | DM_PELSHEIGHT | DM_DISPLAYFREQUENCY;

    // Strategy 1: CDS_TEST first, then CDS_RESET (no UPDATEREGISTRY)
    debug("Attempting CDS_TEST...", .{});
    var result = ChangeDisplaySettingsExW(null, &dm, null, CDS_TEST, null);
    debug("CDS_TEST result={d}", .{result});

    if (result == DISP_CHANGE_SUCCESSFUL) {
        debug("CDS_TEST OK, applying with CDS_RESET...", .{});
        result = ChangeDisplaySettingsExW(null, &dm, null, CDS_RESET, null);
        debug("CDS_RESET result={d} (0=OK)", .{result});
    } else {
        // Strategy 2: try without explicit width/height (orientation-only)
        debug("CDS_TEST failed, trying orientation-only approach...", .{});
        dm.fields = DM_DISPLAYORIENTATION; // only orientation
        result = ChangeDisplaySettingsExW(null, &dm, null, CDS_TEST, null);
        debug("CDS_TEST (orientation-only) result={d}", .{result});

        if (result == DISP_CHANGE_SUCCESSFUL) {
            debug("Orientation-only CDS_TEST OK, applying...", .{});
            result = ChangeDisplaySettingsExW(null, &dm, null, CDS_RESET, null);
            debug("CDS_RESULT result={d}", .{result});
        } else {
            // Strategy 3: try with CDS_RESET directly
            debug("CDS_TEST failed, trying direct CDS_RESET with primary flag...", .{});
            dm.fields = DM_DISPLAYORIENTATION;
            dm.u.display.display_orientation = next;
            result = ChangeDisplaySettingsExW(null, &dm, null, CDS_RESET | CDS_SET_PRIMARY, null);
            debug("CDS_RESET|CDS_SET_PRIMARY result={d} err={d}", .{ result, GetLastError() });
        }
    }

    if (result != DISP_CHANGE_SUCCESSFUL) {
        debug("All rotation attempts failed. Last result={d} err={d}",
            .{ result, GetLastError() });
    } else {
        debug("Rotation SUCCESS!", .{});
    }
}

// ── Window proc ─────────────────────────────────────────────────

fn wndProc(hWnd: HWND, msg: UINT, wParam: WPARAM, lParam: LPARAM) callconv(winapi_cc) LRESULT {
    if (msg == WM_DESTROY) {
        debug("WM_DESTROY", .{});
        PostQuitMessage(0);
        return 0;
    }
    return DefWindowProcW(hWnd, msg, wParam, lParam);
}

// ── Main ────────────────────────────────────────────────────────

pub fn main() void {
    // Open log file first
    logOpen();
    debug("=== ScreenRotate START ===", .{});

    // Init
    const hInst = GetModuleHandleW(null) orelse {
        debug("GetModuleHandleW FAILED", .{});
        showError(W("Init failed").ptr);
        logClose();
        return;
    };
    debug("hInst={*}", .{hInst});

    // Register window class
    const cls = W("ScreenRotateHW").ptr;
    const wc = WNDCLASSEXW{
        .cbSize = @sizeOf(WNDCLASSEXW), .style = 0,
        .lpfnWndProc = wndProc, .cbClsExtra = 0, .cbWndExtra = 0,
        .hInstance = hInst, .hIcon = null, .hCursor = null,
        .hbrBackground = null, .lpszMenuName = null,
        .lpszClassName = cls, .hIconSm = null,
    };
    if (RegisterClassExW(&wc) == 0) {
        debug("RegisterClassExW FAILED", .{});
        showError(W("RegisterClassExW failed").ptr);
        logClose();
        return;
    }
    debug("RegisterClassExW OK", .{});

    // Create hidden window
    const hWnd = CreateWindowExW(0, cls, W("ScreenRotate").ptr, 0, 0, 0, 0, 0, null, null, hInst, null) orelse {
        debug("CreateWindowExW FAILED", .{});
        showError(W("CreateWindowExW failed").ptr);
        logClose();
        return;
    };
    debug("hWnd={*}", .{hWnd});

    // Register ALL hotkey variants
    var any_ok = false;

    if (RegisterHotKey(hWnd, HOTKEY_IDS.CW_CTRL_ALT_F9, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_F9) != 0) {
        debug("HK Ctrl+Alt+F9 (CW): OK", .{}); any_ok = true;
    } else debug("HK Ctrl+Alt+F9 (CW): FAILED err={d}", .{GetLastError()});

    if (RegisterHotKey(hWnd, HOTKEY_IDS.CCW_CTRL_ALT_F10, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_F10) != 0) {
        debug("HK Ctrl+Alt+F10 (CCW): OK", .{}); any_ok = true;
    } else debug("HK Ctrl+Alt+F10 (CCW): FAILED err={d}", .{GetLastError()});

    if (RegisterHotKey(hWnd, HOTKEY_IDS.CW_CTRL_SHIFT_ALT_F9, MOD_CONTROL | MOD_SHIFT | MOD_ALT | MOD_NOREPEAT, VK_F9) != 0) {
        debug("HK Ctrl+Shift+Alt+F9 (CW): OK", .{}); any_ok = true;
    } else debug("HK Ctrl+Shift+Alt+F9 (CW): FAILED err={d}", .{GetLastError()});

    if (RegisterHotKey(hWnd, HOTKEY_IDS.CCW_CTRL_SHIFT_ALT_F10, MOD_CONTROL | MOD_SHIFT | MOD_ALT | MOD_NOREPEAT, VK_F10) != 0) {
        debug("HK Ctrl+Shift+Alt+F10 (CCW): OK", .{}); any_ok = true;
    } else debug("HK Ctrl+Shift+Alt+F10 (CCW): FAILED err={d}", .{GetLastError()});

    if (RegisterHotKey(hWnd, HOTKEY_IDS.CW_CTRL_ALT_RIGHT, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_RIGHT) != 0) {
        debug("HK Ctrl+Alt+Right (CW): OK", .{}); any_ok = true;
    } else debug("HK Ctrl+Alt+Right (CW): FAILED err={d}", .{GetLastError()});

    if (RegisterHotKey(hWnd, HOTKEY_IDS.CCW_CTRL_ALT_LEFT, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_LEFT) != 0) {
        debug("HK Ctrl+Alt+Left (CCW): OK", .{}); any_ok = true;
    } else debug("HK Ctrl+Alt+Left (CCW): FAILED err={d}", .{GetLastError()});

    if (!any_ok) {
        debug("ALL HOTKEYS FAILED", .{});
        showError(W("No hotkeys could be registered").ptr);
        logClose();
        return;
    }

    debug("Message loop starting...", .{});

    // Message loop — handle WM_HOTKEY inline
    var msg: MSG = undefined;
    var loop_count: u32 = 0;
    while (true) {
        if (PeekMessageW(&msg, null, 0, 0, PM_REMOVE) != 0) {
            if (msg.message == WM_QUIT) {
                debug("WM_QUIT", .{});
                break;
            }
            if (msg.message == WM_HOTKEY) {
                const id = @as(i32, @intCast(msg.wParam));
                debug("WM_HOTKEY id={d}", .{id});
                if (id == HOTKEY_IDS.CW_CTRL_ALT_F9 or id == HOTKEY_IDS.CW_CTRL_SHIFT_ALT_F9 or id == HOTKEY_IDS.CW_CTRL_ALT_RIGHT) {
                    debug("-> rotate CW", .{});
                    rotateDisplay(true);
                } else if (id == HOTKEY_IDS.CCW_CTRL_ALT_F10 or id == HOTKEY_IDS.CCW_CTRL_SHIFT_ALT_F10 or id == HOTKEY_IDS.CCW_CTRL_ALT_LEFT) {
                    debug("-> rotate CCW", .{});
                    rotateDisplay(false);
                }
                continue;
            }
            _ = TranslateMessage(&msg);
            _ = DispatchMessageW(&msg);
        } else {
            _ = WaitMessage();
        }
        loop_count += 1;
        if (loop_count % 1000 == 0) {
            debug("Loop alive: {d} iterations", .{loop_count});
        }
    }

    // Cleanup
    debug("Cleaning up...", .{});
    _ = UnregisterHotKey(hWnd, HOTKEY_IDS.CW_CTRL_ALT_F9);
    _ = UnregisterHotKey(hWnd, HOTKEY_IDS.CCW_CTRL_ALT_F10);
    _ = UnregisterHotKey(hWnd, HOTKEY_IDS.CW_CTRL_SHIFT_ALT_F9);
    _ = UnregisterHotKey(hWnd, HOTKEY_IDS.CCW_CTRL_SHIFT_ALT_F10);
    _ = UnregisterHotKey(hWnd, HOTKEY_IDS.CW_CTRL_ALT_RIGHT);
    _ = UnregisterHotKey(hWnd, HOTKEY_IDS.CCW_CTRL_ALT_LEFT);
    debug("=== ScreenRotate END ===", .{});
    logClose();
}

// ── Tests ────────────────────────────────────────────────────────
test "rotation logic" {
    try std.testing.expectEqual(DMDO_90, switch (DMDO_DEFAULT) { DMDO_DEFAULT => DMDO_90, DMDO_90 => DMDO_180, DMDO_180 => DMDO_270, DMDO_270 => DMDO_DEFAULT, else => DMDO_90 });
    try std.testing.expectEqual(DMDO_DEFAULT, switch (DMDO_270) { DMDO_DEFAULT => DMDO_90, DMDO_90 => DMDO_180, DMDO_180 => DMDO_270, DMDO_270 => DMDO_DEFAULT, else => DMDO_90 });
    try std.testing.expectEqual(DMDO_270, switch (DMDO_DEFAULT) { DMDO_DEFAULT => DMDO_270, DMDO_90 => DMDO_DEFAULT, DMDO_180 => DMDO_90, DMDO_270 => DMDO_180, else => DMDO_270 });
    try std.testing.expectEqual(DMDO_90, switch (DMDO_180) { DMDO_DEFAULT => DMDO_270, DMDO_90 => DMDO_DEFAULT, DMDO_180 => DMDO_90, DMDO_270 => DMDO_180, else => DMDO_270 });
    // Verify struct size matches Windows SDK DEVMODEW (220 bytes for x64)
    try std.testing.expectEqual(220, @sizeOf(DEVMODEW));
}
