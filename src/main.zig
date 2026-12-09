const std = @import("std");
const win = std.os.windows;
const logic = @import("logic.zig");
const build_options = @import("build_options");

/// Window title and tray tooltip; the version comes from build.zig.zon.
const app_title = "ScreenRotate v" ++ build_options.version;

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
const UINT32 = u32;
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

// ── DisplayConfig API constants (Windows 7+) ─────────────────
const QDC_ONLY_ACTIVE_PATHS: UINT32 = 2;
const QDC_ALL_PATHS: UINT32 = 1;
const QDC_DATABASE_CURRENT: UINT32 = 4;
const SDC_APPLY: UINT32 = 0x00000080;
const SDC_USE_SUPPLIED_DISPLAY_CONFIG: UINT32 = 0x00000020;
const SDC_ALLOW_CHANGES: UINT32 = 0x00000400;
/// With `SDC_APPLY` and no path or mode arrays: switch to the Extend topology (what Win+P "Extend" does).
const SDC_TOPOLOGY_EXTEND: UINT32 = 0x00000004;

// ── Window messages ────────────────────────────────────────────
const WM_CREATE = 0x0001;
const WM_DESTROY = 0x0002;
const WM_CLOSE = 0x0010;
const WM_QUIT = 0x0012;
const WM_COMMAND = 0x0111;
const WM_HOTKEY = 0x0312;
const WM_TIMER = 0x0113;
const WM_DISPLAYCHANGE = 0x007E;
const WM_USER = 0x0400;
const WM_TRAYICON = WM_USER + 1;
const WM_LBUTTONDBLCLK = 0x0203;
const WM_RBUTTONUP = 0x0205;

// ── Modifier keys ──────────────────────────────────────────────
const MOD_CONTROL = 0x0002;
const MOD_ALT = 0x0001;
const MOD_SHIFT = 0x0004;
const MOD_NOREPEAT = 0x4000;

// ── MessageBox / PeekMessage ──────────────────────────────────
const MB_OK: UINT = 0x00000000;
const MB_ICONERROR: UINT = 0x00000010;
const MB_ICONWARNING: UINT = 0x00000030;
const MB_ICONINFORMATION: UINT = 0x00000040;
const ERROR_ALREADY_EXISTS: DWORD = 183;
const ERROR_INSUFFICIENT_BUFFER: LONG = 122;
const PM_REMOVE: UINT = 0x0001;
const VK_F9 = 0x78;
const VK_F10 = 0x79;
const VK_RIGHT = 0x27;
const VK_LEFT = 0x25;

// ── Window styles ──────────────────────────────────────────────
const COLOR_BTNFACE: i32 = 15;
/// A popup window that is never shown (no `WS_VISIBLE`); `WS_EX_TOOLWINDOW` keeps it out of the taskbar and Alt+Tab.
const WS_POPUP: DWORD = 0x80000000;
const WS_EX_TOOLWINDOW: DWORD = 0x00000080;

// ── Tray icon ──────────────────────────────────────────────────
const NIM_ADD: DWORD = 0;
const NIM_MODIFY: DWORD = 1;
const NIM_DELETE: DWORD = 2;
const NIF_MESSAGE: UINT = 0x00000001;
const NIF_ICON: UINT = 0x00000002;
const NIF_TIP: UINT = 0x00000004;
const NIF_INFO: UINT = 0x00000010;
const NIIF_INFO: DWORD = 0x00000001;

// ── Menu constants ────────────────────────────────────────────
const IDM_EXIT: u16 = 100;
const IDM_EXTEND_NEW: u16 = 101;
const MF_STRING: UINT = 0x00000000;
const MF_GRAYED: UINT = 0x00000001;
const MF_CHECKED: UINT = 0x00000008;
const MF_SEPARATOR: UINT = 0x00000800;
const TPM_RIGHTBUTTON: UINT = 0x0002;

// ── Standard icon/cursor IDs ──────────────────────────────────
const IDI_APPLICATION: LPCWSTR = @ptrFromInt(@as(usize, 32512));
const IDC_ARROW: LPCWSTR = @ptrFromInt(@as(usize, 32512));
// Our custom icon resource (defined in app.rc as 100 ICON)
const IDI_APP: LPCWSTR = @ptrFromInt(@as(usize, 100));

// ── File API constants ─────────────────────────────────────────
const GENERIC_WRITE = 0x40000000;
const GENERIC_READ = 0x80000000;
const FILE_SHARE_READ: DWORD = 1;
const CREATE_ALWAYS = 2;
const OPEN_EXISTING = 3;
const FILE_ATTRIBUTE_NORMAL = 0x00000080;
const INVALID_HANDLE_VALUE = @as(HANDLE, @ptrFromInt(~@as(usize, 0)));
const HANDLE = *anyopaque;

// ── Registry (advapi32) ────────────────────────────────────────
const HKEY = *anyopaque;
/// `(HKEY)(ULONG_PTR)(LONG)0x80000001`: the 32-bit value sign-extended to 64 bits.
const HKEY_CURRENT_USER: HKEY = @ptrFromInt(0xFFFFFFFF80000001);
const KEY_QUERY_VALUE: DWORD = 0x0001;
const KEY_SET_VALUE: DWORD = 0x0002;
const REG_OPTION_NON_VOLATILE: DWORD = 0;
const REG_DWORD: DWORD = 4;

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
    position: POINTL, // 0:  8 bytes
    display_orientation: DWORD, // 8:  4 bytes
    display_fixed_output: DWORD, // 12: 4 bytes
};

const DevModePrinter = extern struct {
    orientation: SHORT,
    paper_size: SHORT,
    paper_length: SHORT,
    paper_width: SHORT,
    scale: SHORT,
    copies: SHORT,
    default_source: SHORT,
    print_quality: SHORT,
};

const DevModeUnion = extern union {
    printer: DevModePrinter,
    display: DevModeDisplay,
};

/// Exact match of Windows DEVMODEW (x64).
/// Field order and types verified against Windows SDK `<wingdi.h>`.
const DEVMODEW = extern struct {
    device_name: [32]WCHAR, // 0:   64
    spec_version: WORD, // 64:  2
    driver_version: WORD, // 66:  2
    size: WORD, // 68:  2
    driver_extra: WORD, // 70:  2
    fields: DWORD, // 72:  4
    u: DevModeUnion, // 76: 16
    color: SHORT, // 92:  2
    duplex: SHORT, // 94:  2
    y_resolution: SHORT, // 96:  2
    tt_option: SHORT, // 98:  2
    collate: SHORT, // 100: 2
    form_name: [32]WCHAR, // 102: 64
    log_pixels: WORD, // 166: 2
    bits_per_pel: DWORD, // 168: 4
    pels_width: DWORD, // 172: 4
    pels_height: DWORD, // 176: 4
    display_flags: DWORD, // 180: 4
    display_frequency: DWORD, // 184: 4
    icm_method: DWORD, // 188: 4
    icm_intent: DWORD, // 192: 4
    media_type: DWORD, // 196: 4
    dither_type: DWORD, // 200: 4
    reserved1: DWORD, // 204: 4
    reserved2: DWORD, // 208: 4
    panning_width: DWORD, // 212: 4
    panning_height: DWORD, // 216: 4
    // Total: 220 bytes
};

const WNDCLASSEXW = extern struct {
    cbSize: UINT,
    style: UINT,
    lpfnWndProc: WNDPROC,
    cbClsExtra: i32,
    cbWndExtra: i32,
    hInstance: HINSTANCE,
    hIcon: ?HICON,
    hCursor: ?HCURSOR,
    hbrBackground: ?HBRUSH,
    lpszMenuName: ?LPCWSTR,
    lpszClassName: LPCWSTR,
    hIconSm: ?HICON,
};

// ── Tray icon notification data structure ─────────────────────
const GUID = extern struct {
    Data1: u32,
    Data2: u16,
    Data3: u16,
    Data4: [8]u8,
};

const NotifyIconTimeoutUnion = extern union {
    uTimeout: UINT,
    uVersion: UINT,
};

/// Full `NOTIFYICONDATAW` of shellapi.h (Vista and later), through `hBalloonIcon`:
/// 976 bytes on x64. `uVersion` stays 0 (no `NIM_SETVERSION`), so the callback
/// `lParam` is the plain mouse message.
const NOTIFYICONDATAW = extern struct {
    cbSize: DWORD,
    hWnd: HWND,
    uID: UINT,
    uFlags: UINT,
    uCallbackMessage: UINT,
    hIcon: ?HICON,
    szTip: [128]WCHAR,
    dwState: DWORD,
    dwStateMask: DWORD,
    szInfo: [256]WCHAR,
    u: NotifyIconTimeoutUnion,
    szInfoTitle: [64]WCHAR,
    dwInfoFlags: DWORD,
    guidItem: GUID,
    hBalloonIcon: ?HICON,
};

// ── Active-window detection types ──────────────────────────────
const POINT = extern struct { x: LONG, y: LONG };
const RECT = extern struct { left: LONG, top: LONG, right: LONG, bottom: LONG };

const MSG = extern struct {
    hwnd: HWND,
    message: UINT,
    wParam: WPARAM,
    lParam: LPARAM,
    time: DWORD,
    pt: extern struct { x: LONG, y: LONG },
    lPrivate: DWORD,
};

const SECURITY_ATTRIBUTES = extern struct {
    nLength: DWORD,
    lpSecurityDescriptor: ?*anyopaque,
    bInheritHandle: BOOL,
};

// ── DisplayConfig types (Windows 7+, exact SDK layout) ─────────

const LUUID = extern struct {
    LowPart: DWORD,
    HighPart: LONG,
};

const DISPLAYCONFIG_2DREGION = extern struct {
    cx: DWORD,
    cy: DWORD,
};

const DISPLAYCONFIG_RATIONAL = extern struct {
    Numerator: UINT32,
    Denominator: UINT32,
};

const DISPLAYCONFIG_VIDEO_SIGNAL_INFO = extern struct {
    pixelRate: u64,
    hSyncFreq: DISPLAYCONFIG_RATIONAL,
    vSyncFreq: DISPLAYCONFIG_RATIONAL,
    activeSize: DISPLAYCONFIG_2DREGION,
    totalSize: DISPLAYCONFIG_2DREGION,
    videoStandard: UINT32,
    scanLineOrdering: UINT32,
};

const DISPLAYCONFIG_TARGET_MODE = extern struct {
    targetVideoSignalInfo: DISPLAYCONFIG_VIDEO_SIGNAL_INFO,
};

const DISPLAYCONFIG_SOURCE_MODE = extern struct {
    width: DWORD,
    height: DWORD,
    pixelFormat: DWORD,
    position: POINTL,
};

const DISPLAYCONFIG_DESKTOP_IMAGE_INFO = extern struct {
    PathSourceSize: DISPLAYCONFIG_2DREGION,
    DesktopImageRegion: DISPLAYCONFIG_2DREGION,
    DesktopImageClip: DISPLAYCONFIG_2DREGION,
};

const DISPLAYCONFIG_MODE_INFO_UNION = extern union {
    targetMode: DISPLAYCONFIG_TARGET_MODE,
    sourceMode: DISPLAYCONFIG_SOURCE_MODE,
    desktopImageInfo: DISPLAYCONFIG_DESKTOP_IMAGE_INFO,
};

const DISPLAYCONFIG_MODE_INFO = extern struct {
    infoType: UINT32,
    id: UINT32,
    adapterId: LUUID,
    u: DISPLAYCONFIG_MODE_INFO_UNION,
};

const DISPLAYCONFIG_PATH_SOURCE_INFO = extern struct {
    adapterId: LUUID,
    id: UINT32,
    modeInfoIdx: UINT32,
    cloneGroupId: UINT32,
};

const DISPLAYCONFIG_PATH_TARGET_INFO = extern struct {
    adapterId: LUUID,
    id: UINT32,
    modeInfoIdx: UINT32,
    outputTechnology: UINT32,
    rotation: UINT32,
    scaling: UINT32,
    refreshRate: DISPLAYCONFIG_RATIONAL,
    scanLineOrdering: UINT32,
    targetAvailable: BOOL,
    statusFlags: UINT32,
};

const DISPLAYCONFIG_PATH_INFO = extern struct {
    sourceInfo: DISPLAYCONFIG_PATH_SOURCE_INFO,
    targetInfo: DISPLAYCONFIG_PATH_TARGET_INFO,
    flags: UINT32,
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

extern "user32" fn RegisterHotKey(
    hWnd: ?HWND,
    id: i32,
    fsModifiers: UINT,
    vk: UINT,
) callconv(winapi_cc) BOOL;

extern "user32" fn UnregisterHotKey(hWnd: ?HWND, id: i32) callconv(winapi_cc) BOOL;

extern "user32" fn CreateWindowExW(
    dwExStyle: DWORD,
    lpClassName: LPCWSTR,
    lpWindowName: LPCWSTR,
    dwStyle: DWORD,
    x: i32,
    y: i32,
    nWidth: i32,
    nHeight: i32,
    hWndParent: ?HWND,
    hMenu: ?HMENU,
    hInstance: ?HINSTANCE,
    lpParam: ?LPVOID,
) callconv(winapi_cc) ?HWND;

extern "user32" fn DefWindowProcW(hWnd: HWND, msg: UINT, wParam: WPARAM, lParam: LPARAM) callconv(winapi_cc) LRESULT;
extern "user32" fn RegisterClassExW(lpWndClass: *const WNDCLASSEXW) callconv(winapi_cc) ATOM;

extern "user32" fn PeekMessageW(
    lpMsg: LPMSG,
    hWnd: ?HWND,
    wMsgFilterMin: UINT,
    wMsgFilterMax: UINT,
    wRemoveMsg: UINT,
) callconv(winapi_cc) BOOL;

extern "user32" fn TranslateMessage(lpMsg: *const anyopaque) callconv(winapi_cc) BOOL;
extern "user32" fn DispatchMessageW(lpMsg: *const anyopaque) callconv(winapi_cc) LRESULT;
extern "user32" fn PostQuitMessage(nExitCode: i32) callconv(winapi_cc) void;
extern "user32" fn MessageBoxW(hWnd: ?HWND, lpText: LPCWSTR, lpCaption: LPCWSTR, uType: UINT) callconv(winapi_cc) i32;
extern "user32" fn WaitMessage() callconv(winapi_cc) BOOL;
extern "user32" fn SetTimer(hWnd: ?HWND, nIDEvent: usize, uElapse: UINT, lpTimerFunc: ?*anyopaque) callconv(winapi_cc) usize;
extern "user32" fn KillTimer(hWnd: ?HWND, uIDEvent: usize) callconv(winapi_cc) BOOL;
extern "user32" fn RegisterWindowMessageW(lpString: LPCWSTR) callconv(winapi_cc) UINT;
extern "user32" fn FindWindowW(lpClassName: ?LPCWSTR, lpWindowName: ?LPCWSTR) callconv(winapi_cc) ?HWND;
extern "user32" fn PostMessageW(hWnd: HWND, msg: UINT, wParam: WPARAM, lParam: LPARAM) callconv(winapi_cc) BOOL;

// ── Window visibility ─────────────────────────────────────────
extern "user32" fn ShowWindow(hWnd: HWND, nCmdShow: i32) callconv(winapi_cc) BOOL;
extern "user32" fn DestroyWindow(hWnd: HWND) callconv(winapi_cc) BOOL;

// ── Standard resources ─────────────────────────────────────────
extern "user32" fn LoadIconW(hInstance: ?HINSTANCE, lpIconName: LPCWSTR) callconv(winapi_cc) ?HICON;
extern "user32" fn LoadCursorW(hInstance: ?HINSTANCE, lpCursorName: LPCWSTR) callconv(winapi_cc) ?HCURSOR;

// ── Popup menu ─────────────────────────────────────────────────
extern "user32" fn CreatePopupMenu() callconv(winapi_cc) HMENU;
extern "user32" fn AppendMenuW(hMenu: HMENU, uFlags: UINT, uIDNewItem: usize, lpNewItem: LPCWSTR) callconv(winapi_cc) BOOL;
extern "user32" fn TrackPopupMenu(hMenu: HMENU, uFlags: UINT, x: i32, y: i32, nReserved: i32, hWnd: HWND, prcRect: ?*RECT) callconv(winapi_cc) BOOL;
extern "user32" fn DestroyMenu(hMenu: HMENU) callconv(winapi_cc) BOOL;

// ── Cursor position (for popup menu location) ──────────────────
extern "user32" fn GetCursorPos(lpPoint: *POINT) callconv(winapi_cc) BOOL;

// ── Active-window & monitor detection (user32.dll) ─────────────
extern "user32" fn GetForegroundWindow() callconv(winapi_cc) HWND;
extern "user32" fn GetWindowRect(hWnd: HWND, lpRect: *RECT) callconv(winapi_cc) BOOL;

// ── DisplayConfig API (Windows 7+, user32.dll) ──────────────────
extern "user32" fn GetDisplayConfigBufferSizes(
    flags: UINT32,
    numPathArrayElements: *UINT32,
    numModeInfoArrayElements: *UINT32,
) callconv(winapi_cc) LONG;

extern "user32" fn QueryDisplayConfig(
    flags: UINT32,
    numPathArrayElements: *UINT32,
    pathArray: ?[*]DISPLAYCONFIG_PATH_INFO,
    numModeInfoArrayElements: *UINT32,
    modeInfoArray: ?[*]DISPLAYCONFIG_MODE_INFO,
    currentTopologyId: ?*UINT32,
) callconv(winapi_cc) LONG;

extern "user32" fn SetDisplayConfig(
    numPathArrayElements: UINT32,
    pathArray: ?[*]const DISPLAYCONFIG_PATH_INFO,
    numModeInfoArrayElements: UINT32,
    modeInfoArray: ?[*]const DISPLAYCONFIG_MODE_INFO,
    flags: UINT32,
) callconv(winapi_cc) LONG;

extern "kernel32" fn GetModuleHandleW(lpModuleName: ?LPCWSTR) callconv(winapi_cc) ?HINSTANCE;
extern "kernel32" fn GetModuleFileNameW(hModule: ?HINSTANCE, lpFilename: [*]u16, nSize: DWORD) callconv(winapi_cc) DWORD;
extern "kernel32" fn CreateFileW(
    lpFileName: LPCWSTR,
    dwDesiredAccess: DWORD,
    dwShareMode: DWORD,
    lpSecurityAttributes: ?*SECURITY_ATTRIBUTES,
    dwCreationDisposition: DWORD,
    dwFlagsAndAttributes: DWORD,
    hTemplateFile: ?HANDLE,
) callconv(winapi_cc) HANDLE;
extern "kernel32" fn WriteFile(
    hFile: HANDLE,
    lpBuffer: *const anyopaque,
    nNumberOfBytesToWrite: DWORD,
    lpNumberOfBytesWritten: *DWORD,
    lpOverlapped: ?*anyopaque,
) callconv(winapi_cc) BOOL;
extern "kernel32" fn CloseHandle(hObject: HANDLE) callconv(winapi_cc) BOOL;
extern "kernel32" fn CreateMutexW(lpMutexAttributes: ?*anyopaque, bInitialOwner: BOOL, lpName: LPCWSTR) callconv(winapi_cc) ?HANDLE;
extern "kernel32" fn GetLastError() callconv(winapi_cc) DWORD;
extern "kernel32" fn Sleep(dwMilliseconds: DWORD) callconv(winapi_cc) void;
extern "kernel32" fn GetCommandLineW() callconv(winapi_cc) LPCWSTR;

// ── Tray icon API ──────────────────────────────────────────────
extern "shell32" fn Shell_NotifyIconW(dwMessage: DWORD, lpData: *NOTIFYICONDATAW) callconv(winapi_cc) BOOL;

// ── Registry API ───────────────────────────────────────────────
extern "advapi32" fn RegCreateKeyExW(
    hKey: HKEY,
    lpSubKey: LPCWSTR,
    Reserved: DWORD,
    lpClass: ?LPCWSTR,
    dwOptions: DWORD,
    samDesired: DWORD,
    lpSecurityAttributes: ?*SECURITY_ATTRIBUTES,
    phkResult: *HKEY,
    lpdwDisposition: ?*DWORD,
) callconv(winapi_cc) LONG;
extern "advapi32" fn RegSetValueExW(hKey: HKEY, lpValueName: LPCWSTR, Reserved: DWORD, dwType: DWORD, lpData: [*]const u8, cbData: DWORD) callconv(winapi_cc) LONG;
extern "advapi32" fn RegQueryValueExW(hKey: HKEY, lpValueName: LPCWSTR, lpReserved: ?*DWORD, lpType: ?*DWORD, lpData: [*]u8, lpcbData: *DWORD) callconv(winapi_cc) LONG;
extern "advapi32" fn RegCloseKey(hKey: HKEY) callconv(winapi_cc) LONG;
// Debug build: full file logging to screenrotator.log
// ReleaseSmall build: all logging stripped at compile time
const enable_logging = switch (@import("builtin").mode) {
    .Debug => true,
    else => false,
};

// ── File logger ──────────────────────────────────────────────────

var gLogFile: HANDLE = undefined;
var gLogBuf: [512]u8 = undefined;

fn logOpen() void {
    if (comptime !enable_logging) return;
    var exe_buf: [260]u16 = undefined;
    const len = GetModuleFileNameW(null, &exe_buf, exe_buf.len);
    if (len == 0 or len >= exe_buf.len) {
        gLogFile = CreateFileW(
            W("screenrotator.log").ptr,
            GENERIC_WRITE,
            0,
            null,
            CREATE_ALWAYS,
            FILE_ATTRIBUTE_NORMAL,
            null,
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
        @as(LPCWSTR, @ptrCast(&exe_buf)),
        GENERIC_WRITE,
        0,
        null,
        CREATE_ALWAYS,
        FILE_ATTRIBUTE_NORMAL,
        null,
    );
}

fn logClose() void {
    if (comptime !enable_logging) return;
    if (@intFromPtr(gLogFile) != @intFromPtr(INVALID_HANDLE_VALUE)) {
        _ = CloseHandle(gLogFile);
    }
}

fn debug(comptime fmt: []const u8, args: anytype) void {
    if (comptime !enable_logging) return;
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

fn showMessage(msg: LPCWSTR, icon: UINT) void {
    _ = MessageBoxW(null, msg, W("ScreenRotate").ptr, MB_OK | icon);
}

const hotkeys_taken_text =
    "Ctrl+Alt+Left and Ctrl+Alt+Right are already used by another program, so ScreenRotate cannot start.\n\n" ++
    "Common causes:\n" ++
    "- An older ScreenRotate is still running (for example v1.0.0 started from the Startup folder). " ++
    "Exit it from its tray icon or Task Manager, and remove its shortcut from shell:startup.\n" ++
    "- The graphics driver's rotation hotkeys (Intel Graphics Command Center: System > Hotkeys). Turn them off.";

/// Startup message when no hotkey could be registered for a reason other than
/// another program holding it; shows the Windows error code.
fn showHotkeyError(code: DWORD) void {
    const head = "Hotkeys could not be registered (Windows error ";
    var buf: [96:0]u16 = undefined;
    var n: usize = 0;
    for (head) |c| {
        buf[n] = c;
        n += 1;
    }
    var digits: [10]u8 = undefined;
    const text = std.fmt.bufPrint(&digits, "{d}", .{code}) catch "?";
    for (text) |c| {
        buf[n] = c;
        n += 1;
    }
    buf[n] = ')';
    buf[n + 1] = '.';
    buf[n + 2] = 0;
    showError(&buf);
}

// ── Global window / tray state ─────────────────────────────────
const window_class = W("ScreenRotateHW").ptr;
var g_hWnd: HWND = undefined;
var g_nid: NOTIFYICONDATAW = undefined;
/// Registered window messages; their ids are handed out per session.
var g_msg_taskbar_created: UINT = 0;
var g_msg_show_running: UINT = 0;
/// The icon is in the notification area right now.
var g_tray_added = false;
/// A balloon is owed; it is shown as soon as the icon exists.
var g_balloon_pending = false;
/// `NIM_ADD` retries made since the last `startTrayIcon`.
var g_tray_attempts: u32 = 0;
/// "Extend new displays" is on: the tray menu item, saved in the registry.
var g_extend_enabled = false;
/// Display targets connected at the last observation; null until one succeeds.
var g_target_count: ?u32 = null;

const tray_retry_timer_id: usize = 1;
const extend_timer_id: usize = 2;
const balloon_title = "ScreenRotate is running";
const balloon_text = "Ctrl+Alt+Right / Ctrl+Alt+Left rotate the screen. Right-click the tray icon to exit.";
const extend_balloon_title = "Switched to Extend";
const extend_balloon_text = "A new display was connected in Duplicate mode; ScreenRotate extended the desktop.";
/// `HKCU` key of the setting; the MSI writes its `Installed` value there too.
const settings_key = W("Software\\sotola122\\ScreenRotate").ptr;
const extend_value_name = W("ExtendNewDisplays").ptr;

// ── Tray icon helpers ───────────────────────────────────────────

fn initTrayData(hWnd: HWND) void {
    const hInst = GetModuleHandleW(null);
    g_nid = std.mem.zeroes(NOTIFYICONDATAW);
    g_nid.cbSize = @sizeOf(NOTIFYICONDATAW);
    g_nid.hWnd = hWnd;
    g_nid.uID = 1;
    g_nid.uFlags = NIF_MESSAGE | NIF_TIP | NIF_ICON;
    g_nid.uCallbackMessage = WM_TRAYICON;
    g_nid.hIcon = LoadIconW(hInst, IDI_APP);
    // Set tooltip text: "ScreenRotate v<version>"
    const tip = comptime W(app_title);
    @memcpy(g_nid.szTip[0..tip.data.len], &tip.data);
}

/// Asks the shell for the icon; returns whether it accepted it.
fn addTrayIcon() bool {
    const ok = Shell_NotifyIconW(NIM_ADD, &g_nid) != 0;
    debug("Shell_NotifyIconW(NIM_ADD) -> {s}, GetLastError={d}", .{ if (ok) "ok" else "FAILED", GetLastError() });
    return ok;
}

/// The icon is in the notification area: stop retrying and show an owed balloon.
fn trayIconAdded(hWnd: HWND) void {
    g_tray_added = true;
    _ = KillTimer(hWnd, tray_retry_timer_id);
    if (g_balloon_pending) showBalloon();
}

/// Adds the icon at window creation and again on `TaskbarCreated`. When the
/// shell refuses (it is not ready at sign-in), `retryTrayIcon` keeps trying
/// from a timer.
fn startTrayIcon(hWnd: HWND) void {
    initTrayData(hWnd);
    g_tray_added = false;
    g_tray_attempts = 0;
    if (addTrayIcon()) {
        trayIconAdded(hWnd);
        return;
    }
    _ = SetTimer(hWnd, tray_retry_timer_id, logic.tray_retry_interval_ms, null);
}

fn retryTrayIcon(hWnd: HWND) void {
    g_tray_attempts += 1;
    debug("retryTrayIcon: attempt {d}", .{g_tray_attempts});
    // A NIM_ADD that timed out can still have created the icon; NIM_MODIFY succeeds only then.
    if (addTrayIcon() or Shell_NotifyIconW(NIM_MODIFY, &g_nid) != 0) {
        trayIconAdded(hWnd);
        return;
    }
    if (!logic.trayRetryAgain(g_tray_attempts)) {
        _ = KillTimer(hWnd, tray_retry_timer_id);
        debug("retryTrayIcon: giving up after {d} attempts", .{g_tray_attempts});
    }
}

/// Shows the "ScreenRotate is running" balloon, or as soon as the icon exists.
fn showBalloon() void {
    if (!g_tray_added) {
        g_balloon_pending = true;
        return;
    }
    g_balloon_pending = false;
    sendBalloon(balloon_title, balloon_text);
}

/// Shows a balloon on the tray icon, which has to exist.
fn sendBalloon(comptime title_text: []const u8, comptime body_text: []const u8) void {
    var nid = g_nid;
    nid.uFlags = NIF_INFO;
    nid.dwInfoFlags = NIIF_INFO;
    const title = comptime W(title_text);
    const text = comptime W(body_text);
    @memcpy(nid.szInfoTitle[0..title.data.len], &title.data);
    @memcpy(nid.szInfo[0..text.data.len], &text.data);
    const ok = Shell_NotifyIconW(NIM_MODIFY, &nid) != 0;
    debug("sendBalloon: Shell_NotifyIconW(NIM_MODIFY, NIF_INFO) -> {s}, GetLastError={d}", .{ if (ok) "ok" else "FAILED", GetLastError() });
}

fn removeTrayIcon() void {
    _ = Shell_NotifyIconW(NIM_DELETE, &g_nid);
    debug("removeTrayIcon: Shell_NotifyIconW(NIM_DELETE)", .{});
}

// ── Extend new displays ─────────────────────────────────────────

/// Opens `HKCU\Software\sotola122\ScreenRotate`, creating it when it is missing.
fn openSettingsKey() ?HKEY {
    var key: HKEY = undefined;
    const status = RegCreateKeyExW(HKEY_CURRENT_USER, settings_key, 0, null, REG_OPTION_NON_VOLATILE, KEY_QUERY_VALUE | KEY_SET_VALUE, null, &key, null);
    if (status != 0) {
        debug("RegCreateKeyExW FAILED: {d}", .{status});
        return null;
    }
    return key;
}

/// The saved setting; off when the value is missing or is not a nonzero `REG_DWORD`.
fn loadExtendSetting() bool {
    const key = openSettingsKey() orelse return false;
    defer _ = RegCloseKey(key);
    var value: DWORD = 0;
    var kind: DWORD = 0;
    var size: DWORD = @sizeOf(DWORD);
    const status = RegQueryValueExW(key, extend_value_name, null, &kind, @ptrCast(&value), &size);
    return status == 0 and kind == REG_DWORD and size == @sizeOf(DWORD) and value != 0;
}

fn saveExtendSetting(enabled: bool) void {
    const key = openSettingsKey() orelse return;
    defer _ = RegCloseKey(key);
    const value: DWORD = @intFromBool(enabled);
    const status = RegSetValueExW(key, extend_value_name, 0, REG_DWORD, @ptrCast(&value), @sizeOf(DWORD));
    debug("RegSetValueExW(ExtendNewDisplays={d}) -> {d} (0=success)", .{ value, status });
}

/// The path array of one `QueryDisplayConfig` call: `buf` is the allocation
/// to free, `len` the number of entries the call filled.
const DisplayPaths = struct {
    buf: []DISPLAYCONFIG_PATH_INFO,
    len: usize,
};

/// Reads the paths for `flags`; `topology` receives the topology ID and has to
/// be non-null exactly for `QDC_DATABASE_CURRENT`. The configuration can grow
/// between the size query and the read (`ERROR_INSUFFICIENT_BUFFER`), so that
/// case is tried again.
fn queryPaths(flags: UINT32, topology: ?*UINT32) ?DisplayPaths {
    const allocator = std.heap.page_allocator;
    var attempt: u32 = 0;
    while (attempt < 3) : (attempt += 1) {
        var num_paths: UINT32 = 0;
        var num_modes: UINT32 = 0;
        const sizes = GetDisplayConfigBufferSizes(flags, &num_paths, &num_modes);
        if (sizes != 0) {
            debug("GetDisplayConfigBufferSizes(0x{x}) FAILED: {d}", .{ flags, sizes });
            return null;
        }
        const paths = allocator.alloc(DISPLAYCONFIG_PATH_INFO, num_paths) catch return null;
        const modes = allocator.alloc(DISPLAYCONFIG_MODE_INFO, num_modes) catch {
            allocator.free(paths);
            return null;
        };
        defer allocator.free(modes);
        const status = QueryDisplayConfig(flags, &num_paths, paths.ptr, &num_modes, modes.ptr, topology);
        if (status == 0) return .{ .buf = paths, .len = num_paths };
        allocator.free(paths);
        if (status != ERROR_INSUFFICIENT_BUFFER) {
            debug("QueryDisplayConfig(0x{x}) FAILED: {d}", .{ flags, status });
            return null;
        }
    }
    return null;
}

fn sameTarget(a: *const DISPLAYCONFIG_PATH_TARGET_INFO, b: *const DISPLAYCONFIG_PATH_TARGET_INFO) bool {
    return a.id == b.id and a.adapterId.LowPart == b.adapterId.LowPart and a.adapterId.HighPart == b.adapterId.HighPart;
}

/// Number of distinct connected display targets. `QDC_ALL_PATHS` lists a
/// monitor once per source that can drive it, so the paths with
/// `targetAvailable` are counted by (adapter, target id).
fn countConnectedTargets(paths: []const DISPLAYCONFIG_PATH_INFO) u32 {
    var count: u32 = 0;
    for (paths, 0..) |*path, i| {
        if (path.targetInfo.targetAvailable == 0) continue;
        const seen = for (paths[0..i]) |*earlier| {
            if (earlier.targetInfo.targetAvailable != 0 and sameTarget(&earlier.targetInfo, &path.targetInfo)) break true;
        } else false;
        if (!seen) count += 1;
    }
    return count;
}

fn connectedTargetCount() ?u32 {
    const all = queryPaths(QDC_ALL_PATHS, null) orelse return null;
    defer std.heap.page_allocator.free(all.buf);
    return countConnectedTargets(all.buf[0..all.len]);
}

fn currentTopology() ?logic.Topology {
    var id: UINT32 = 0;
    const current = queryPaths(QDC_DATABASE_CURRENT, &id) orelse return null;
    std.heap.page_allocator.free(current.buf);
    return @enumFromInt(id);
}

/// The display configuration settled after a `WM_DISPLAYCHANGE`. Whether to
/// act is `logic.shouldExtend`'s decision; this reads the state and applies it.
fn extendNewDisplay() void {
    const count = connectedTargetCount() orelse {
        debug("extend check: cannot count the display targets", .{});
        return;
    };
    const previous = g_target_count orelse count;
    g_target_count = count;
    const topology = currentTopology() orelse {
        debug("extend check: cannot read the topology", .{});
        return;
    };
    debug("extend check: targets {d} -> {d}, topology {d}, setting {s}", .{ previous, count, @intFromEnum(topology), if (g_extend_enabled) "on" else "off" });
    if (!logic.shouldExtend(g_extend_enabled, previous, count, topology)) return;
    const status = SetDisplayConfig(0, null, 0, null, SDC_APPLY | SDC_TOPOLOGY_EXTEND);
    debug("extend check: SetDisplayConfig(SDC_TOPOLOGY_EXTEND) -> {d} (0=success)", .{status});
    if (status == 0 and g_tray_added) sendBalloon(extend_balloon_title, extend_balloon_text);
}

/// Rotates the monitor that holds the foreground window using the SetDisplayConfig API (Windows 7+).
/// Which monitor and which orientation come from `logic.zig`; this function only
/// reads the display state from the OS and writes the result back.
/// Falls back to ChangeDisplaySettingsExW + swapped resolution if SetDisplayConfig fails.
fn rotateDisplay(dir: logic.Direction) void {
    debug("rotateDisplay(dir={s})", .{@tagName(dir)});

    // ── Step 1: Query buffer sizes ──
    var numPaths: UINT32 = 0;
    var numModes: UINT32 = 0;
    var status = GetDisplayConfigBufferSizes(QDC_ONLY_ACTIVE_PATHS, &numPaths, &numModes);
    if (status != 0) {
        debug("GetDisplayConfigBufferSizes FAILED: {d}, trying fallback", .{status});
        retryWithSwappedResolution(dir);
        return;
    }
    debug("GetDisplayConfigBufferSizes: {d} paths, {d} modes", .{ numPaths, numModes });

    if (numPaths == 0 or numModes == 0) {
        debug("No paths or modes available, trying fallback", .{});
        retryWithSwappedResolution(dir);
        return;
    }

    // ── Step 2: Allocate arrays ──
    const allocator = std.heap.page_allocator;
    const pathArray = allocator.alloc(DISPLAYCONFIG_PATH_INFO, numPaths) catch {
        debug("Allocation failed for path array, trying fallback", .{});
        retryWithSwappedResolution(dir);
        return;
    };
    defer allocator.free(pathArray);
    const modeInfoArray = allocator.alloc(DISPLAYCONFIG_MODE_INFO, numModes) catch {
        debug("Allocation failed for mode info array, trying fallback", .{});
        retryWithSwappedResolution(dir);
        return;
    };
    defer allocator.free(modeInfoArray);
    const pathRects = allocator.alloc(?logic.Rect, numPaths) catch {
        debug("Allocation failed for path rect array, trying fallback", .{});
        retryWithSwappedResolution(dir);
        return;
    };
    defer allocator.free(pathRects);

    // ── Step 3: Query current display config ──
    status = QueryDisplayConfig(
        QDC_ONLY_ACTIVE_PATHS,
        &numPaths,
        pathArray.ptr,
        &numModes,
        modeInfoArray.ptr,
        null,
    );
    if (status != 0) {
        debug("QueryDisplayConfig FAILED: {d}, trying fallback", .{status});
        retryWithSwappedResolution(dir);
        return;
    }
    debug("QueryDisplayConfig OK: got {d} paths, {d} modes", .{ numPaths, numModes });

    // ── Step 4: Get active foreground window center ──
    // We detect which monitor the currently focused window is on,
    // not the cursor position. This is more reliable because
    // rotating a monitor may cause Windows to move the cursor.
    // Without a usable foreground window the hit point is (0,0).
    var foreground: ?logic.Rect = null;
    const hForeWnd = GetForegroundWindow();
    if (@intFromPtr(hForeWnd) != 0) {
        var wndRect: RECT = undefined;
        if (GetWindowRect(hForeWnd, &wndRect) != 0) {
            foreground = .{ .left = wndRect.left, .top = wndRect.top, .right = wndRect.right, .bottom = wndRect.bottom };
            debug("Active window: hWnd={*} rect=({d},{d})-({d},{d})", .{ hForeWnd, wndRect.left, wndRect.top, wndRect.right, wndRect.bottom });
        } else {
            debug("GetWindowRect FAILED, falling back to (0,0)", .{});
        }
    } else {
        debug("GetForegroundWindow FAILED, falling back to (0,0)", .{});
    }
    const hitPoint = logic.hitPoint(foreground);
    debug("Hit point: ({d},{d})", .{ hitPoint.x, hitPoint.y });

    // ── Step 5: Find path whose desktop rect contains the window center ──
    // Hit-test: for each active path, compute its desktop rectangle
    // (source position + target dimensions) and check if window center
    // falls inside. This is robust regardless of cursor position or
    // display topology changes after rotation. The first path that
    // contains the point wins; when none does, path 0 is rotated.
    for (pathArray[0..numPaths], pathRects[0..numPaths], 0..) |*path, *slot, i| {
        slot.* = pathDesktopRect(path, modeInfoArray[0..numModes]);
        if (slot.*) |r| {
            debug("  path[{d}] rect=({d},{d})-({d},{d})", .{ i, r.left, r.top, r.right, r.bottom });
        } else {
            debug("  path[{d}] skipped", .{i});
        }
    }
    const targetIdx = logic.selectPath(pathRects[0..numPaths], hitPoint);
    debug("Selected path[{d}]", .{targetIdx});

    // ── Step 6: Read current rotation and compute new one ──
    // DISPLAYCONFIG_ROTATION (1-4) → DMDO (0-3), one step, and back.
    const curRotation = pathArray[targetIdx].targetInfo.rotation;
    debug("Current rotation (DISPLAYCONFIG): {d}", .{curRotation});
    debug("Current orientation (DMDO): {d}", .{logic.fromDisplayConfig(curRotation)});
    const nextRotation: UINT32 = logic.rotationStep(dir, curRotation);
    debug("Target rotation (DISPLAYCONFIG): {d}", .{nextRotation});

    // ── Step 7: Modify the path's target rotation ──
    pathArray[targetIdx].targetInfo.rotation = nextRotation;

    // ── Step 8: Apply via SetDisplayConfig ──
    status = SetDisplayConfig(
        numPaths,
        pathArray.ptr,
        numModes,
        modeInfoArray.ptr,
        SDC_APPLY | SDC_USE_SUPPLIED_DISPLAY_CONFIG | SDC_ALLOW_CHANGES,
    );
    debug("SetDisplayConfig result={d} (0=success)", .{status});

    if (status == 0) {
        debug("SetDisplayConfig SUCCESS!", .{});
    } else {
        debug("SetDisplayConfig FAILED ({d}), trying ChangeDisplaySettingsExW fallback", .{status});
        retryWithSwappedResolution(dir);
    }
}

/// The desktop rectangle of one active display path: the source mode gives the
/// position, the target mode (when the path has one) the physical size.
/// `null` for a path that `logic.pathRect` skips.
fn pathDesktopRect(path: *const DISPLAYCONFIG_PATH_INFO, modes: []const DISPLAYCONFIG_MODE_INFO) ?logic.Rect {
    const count: u32 = @intCast(modes.len);
    const source: ?logic.SourceMode = if (logic.modeIndex(path.sourceInfo.modeInfoIdx, count)) |i| blk: {
        if (modes[i].infoType != logic.mode_info_source) break :blk null;
        const sm = modes[i].u.sourceMode;
        break :blk .{ .x = sm.position.x, .y = sm.position.y, .width = sm.width, .height = sm.height };
    } else null;
    const target: ?logic.Size = if (logic.modeIndex(path.targetInfo.modeInfoIdx, count)) |i| blk: {
        if (modes[i].infoType != logic.mode_info_target) break :blk null;
        const active = modes[i].u.targetMode.targetVideoSignalInfo.activeSize;
        break :blk .{ .width = active.cx, .height = active.cy };
    } else null;
    return logic.pathRect(path.flags, source, target);
}

/// Fallback: use EnumDisplaySettingsW + ChangeDisplaySettingsExW with swapped
/// pels_width/pels_height (same as the original function's approach).
fn retryWithSwappedResolution(dir: logic.Direction) void {
    debug("retryWithSwappedResolution(dir={s})", .{@tagName(dir)});

    var dm: DEVMODEW = std.mem.zeroes(DEVMODEW);
    dm.size = @sizeOf(DEVMODEW);
    debug("DEVMODEW.sizeOf={d}", .{@sizeOf(DEVMODEW)});

    if (EnumDisplaySettingsW(null, ENUM_CURRENT_SETTINGS, &dm) == 0) {
        debug("  EnumDisplaySettingsW FAILED", .{});
        return;
    }

    debug("  fields=0x{x} pels={d}x{d} bpp={d} freq={d}", .{ dm.fields, dm.pels_width, dm.pels_height, dm.bits_per_pel, dm.display_frequency });

    const cur = dm.u.display.display_orientation;
    debug("  Current orientation: {d}", .{cur});

    const next = logic.nextOrientation(dir, cur);
    debug("  Target orientation: {d}", .{next});

    dm.u.display.display_orientation = next;
    dm.u.display.display_fixed_output = 0;

    // Swap pels_width and pels_height when the turn changes between landscape and portrait
    if (logic.swapsDimensions(cur, next)) {
        const temp = dm.pels_width;
        dm.pels_width = dm.pels_height;
        dm.pels_height = temp;
    }

    dm.fields = DM_DISPLAYORIENTATION | DM_BITSPERPEL | DM_PELSWIDTH | DM_PELSHEIGHT | DM_DISPLAYFREQUENCY;

    debug("  Attempting CDS_TEST...", .{});
    var result = ChangeDisplaySettingsExW(null, &dm, null, CDS_TEST, null);
    debug("  CDS_TEST result={d}", .{result});

    if (result == DISP_CHANGE_SUCCESSFUL) {
        debug("  CDS_TEST OK, applying with CDS_RESET...", .{});
        result = ChangeDisplaySettingsExW(null, &dm, null, CDS_RESET, null);
        debug("  CDS_RESET result={d} (0=OK)", .{result});
    } else {
        debug("  CDS_TEST failed, trying orientation-only...", .{});
        dm.fields = DM_DISPLAYORIENTATION;
        result = ChangeDisplaySettingsExW(null, &dm, null, CDS_TEST, null);
        debug("  CDS_TEST (orientation-only) result={d}", .{result});

        if (result == DISP_CHANGE_SUCCESSFUL) {
            debug("  Orientation-only CDS_TEST OK, applying...", .{});
            result = ChangeDisplaySettingsExW(null, &dm, null, CDS_RESET, null);
            debug("  CDS_RESULT result={d}", .{result});
        } else {
            debug("  Trying direct CDS_RESET with primary flag...", .{});
            dm.fields = DM_DISPLAYORIENTATION;
            dm.u.display.display_orientation = next;
            result = ChangeDisplaySettingsExW(null, &dm, null, CDS_RESET | CDS_SET_PRIMARY, null);
            debug("  CDS_RESET|CDS_SET_PRIMARY result={d} err={d}", .{ result, GetLastError() });
        }
    }

    if (result == DISP_CHANGE_SUCCESSFUL) {
        debug("  Fallback rotation SUCCESS!", .{});
    } else {
        debug("  All fallback attempts failed. Last result={d} err={d}", .{ result, GetLastError() });
    }
}

// ── Window proc ─────────────────────────────────────────────────

fn wndProc(hWnd: HWND, msg: UINT, wParam: WPARAM, lParam: LPARAM) callconv(winapi_cc) LRESULT {
    if (msg == WM_CREATE) {
        debug("WM_CREATE", .{});
        startTrayIcon(hWnd);
        return 0;
    }
    if (msg == WM_TIMER) {
        if (wParam == tray_retry_timer_id) retryTrayIcon(hWnd);
        if (wParam == extend_timer_id) {
            _ = KillTimer(hWnd, extend_timer_id);
            extendNewDisplay();
        }
        return 0;
    }
    if (msg == WM_DISPLAYCHANGE) {
        // Also sent for resolution changes and our own rotation; wait until the topology has settled.
        _ = SetTimer(hWnd, extend_timer_id, logic.extend_debounce_ms, null);
        return 0;
    }
    if (g_msg_taskbar_created != 0 and msg == g_msg_taskbar_created) {
        debug("TaskbarCreated — adding the tray icon again", .{});
        startTrayIcon(hWnd);
        return 0;
    }
    if (g_msg_show_running != 0 and msg == g_msg_show_running) {
        debug("ShowRunning from a second launch", .{});
        showBalloon();
        return 0;
    }
    if (msg == WM_CLOSE) {
        debug("WM_CLOSE — destroying the hidden window", .{});
        _ = DestroyWindow(hWnd);
        return 0;
    }
    if (msg == WM_DESTROY) {
        debug("WM_DESTROY", .{});
        _ = KillTimer(hWnd, tray_retry_timer_id);
        _ = KillTimer(hWnd, extend_timer_id);
        removeTrayIcon();
        PostQuitMessage(0);
        return 0;
    }
    if (msg == WM_TRAYICON) {
        if (@as(usize, @intCast(lParam)) == WM_RBUTTONUP) {
            debug("WM_TRAYICON: right-click — popup menu", .{});
            var pt: POINT = undefined;
            _ = GetCursorPos(&pt);
            const hMenu = CreatePopupMenu();
            if (@intFromPtr(hMenu) != 0) {
                _ = AppendMenuW(hMenu, MF_STRING | MF_GRAYED, 0, W(app_title).ptr);
                _ = AppendMenuW(hMenu, MF_STRING | MF_GRAYED, 0, W("Hotkeys: Ctrl+Alt+Right / Ctrl+Alt+Left").ptr);
                _ = AppendMenuW(hMenu, MF_STRING | (if (g_extend_enabled) MF_CHECKED else 0), IDM_EXTEND_NEW, W("Extend new displays").ptr);
                _ = AppendMenuW(hMenu, MF_SEPARATOR, 0, W("").ptr);
                _ = AppendMenuW(hMenu, MF_STRING, IDM_EXIT, W("Exit").ptr);
                _ = TrackPopupMenu(hMenu, TPM_RIGHTBUTTON, pt.x, pt.y, 0, hWnd, null);
                _ = DestroyMenu(hMenu);
            }
            return 0;
        }
        return 0;
    }
    if (msg == WM_COMMAND) {
        const cmd = @as(u16, @truncate(@as(usize, @intCast(wParam))));
        if (cmd == IDM_EXIT) {
            debug("WM_COMMAND: IDM_EXIT", .{});
            _ = DestroyWindow(hWnd);
            return 0;
        }
        if (cmd == IDM_EXTEND_NEW) {
            g_extend_enabled = !g_extend_enabled;
            debug("WM_COMMAND: Extend new displays -> {s}", .{if (g_extend_enabled) "on" else "off"});
            saveExtendSetting(g_extend_enabled);
            return 0;
        }
        return 0;
    }
    return DefWindowProcW(hWnd, msg, wParam, lParam);
}

// ── Main ────────────────────────────────────────────────────────

pub fn main() void {
    // Open log file first
    logOpen();
    debug("=== ScreenRotate START ===", .{});

    // One instance per user session: a second copy could not register the
    // hotkeys anyway. The handle stays open until the process exits.
    _ = CreateMutexW(null, 0, W("Local\\ScreenRotate.sotola122.SingleInstance").ptr);
    const already_running = GetLastError() == ERROR_ALREADY_EXISTS;
    g_msg_show_running = RegisterWindowMessageW(W("ScreenRotate.ShowRunning").ptr);
    if (already_running) {
        debug("Another instance is running", .{});
        // Ask the running instance to show its balloon and exit silently; the
        // dialog is only for the case that its window cannot be found.
        if (g_msg_show_running != 0) {
            if (FindWindowW(window_class, null)) |running| {
                if (PostMessageW(running, g_msg_show_running, 0, 0) != 0) {
                    debug("Posted ShowRunning to the running instance; exiting", .{});
                    logClose();
                    return;
                }
            }
        }
        showMessage(W("ScreenRotate is already running. Its icon is in the notification area (system tray).").ptr, MB_ICONINFORMATION);
        logClose();
        return;
    }

    // Started by the user (no --autostart from the Run key): confirm with a balloon.
    g_balloon_pending = !logic.hasArg(std.mem.span(GetCommandLineW()), logic.autostart_flag);
    debug("balloon pending={}", .{g_balloon_pending});
    g_msg_taskbar_created = RegisterWindowMessageW(W("TaskbarCreated").ptr);

    g_extend_enabled = loadExtendSetting();
    debug("Extend new displays: {s}", .{if (g_extend_enabled) "on" else "off"});
    g_target_count = connectedTargetCount();
    debug("Connected display targets at start: {?d}", .{g_target_count});

    // Init
    const hInst = GetModuleHandleW(null) orelse {
        debug("GetModuleHandleW FAILED", .{});
        showError(W("Init failed").ptr);
        logClose();
        return;
    };
    debug("hInst={*}", .{hInst});

    // Register window class with icon and cursor
    const wc = WNDCLASSEXW{
        .cbSize = @sizeOf(WNDCLASSEXW),
        .style = 0,
        .lpfnWndProc = wndProc,
        .cbClsExtra = 0,
        .cbWndExtra = 0,
        .hInstance = hInst,
        .hIcon = LoadIconW(hInst, IDI_APP),
        .hCursor = LoadCursorW(null, IDC_ARROW),
        .hbrBackground = @as(?HBRUSH, @ptrFromInt(@as(usize, @intCast(COLOR_BTNFACE + 1)))),
        .lpszMenuName = null,
        .lpszClassName = window_class,
        .hIconSm = LoadIconW(hInst, IDI_APP),
    };
    if (RegisterClassExW(&wc) == 0) {
        debug("RegisterClassExW FAILED", .{});
        showError(W("RegisterClassExW failed").ptr);
        logClose();
        return;
    }
    debug("RegisterClassExW OK", .{});

    // Hidden top-level window, never shown. Unlike a message-only window it
    // receives the broadcast TaskbarCreated and the close message of the installer.
    const hWnd = CreateWindowExW(
        WS_EX_TOOLWINDOW,
        window_class,
        W(app_title).ptr,
        WS_POPUP,
        0,
        0,
        0,
        0,
        null,
        null,
        hInst,
        null,
    ) orelse {
        debug("CreateWindowExW FAILED", .{});
        showError(W("CreateWindowExW failed").ptr);
        logClose();
        return;
    };
    debug("hWnd={*}", .{hWnd});
    g_hWnd = hWnd;

    // Delay before registering hotkeys
    debug("Sleeping 2000ms before registering hotkeys...", .{});
    Sleep(2000);
    debug("Sleep done, registering hotkeys...", .{});

    // Register hotkeys: Ctrl+Alt+→ (CW) and Ctrl+Alt+← (CCW)
    var err_cw: DWORD = 0;
    if (RegisterHotKey(hWnd, logic.hotkey_cw_right, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_RIGHT) != 0) {
        debug("HK Ctrl+Alt+Right (CW): OK", .{});
    } else {
        err_cw = GetLastError();
        debug("HK Ctrl+Alt+Right (CW): FAILED err={d}", .{err_cw});
    }

    var err_ccw: DWORD = 0;
    if (RegisterHotKey(hWnd, logic.hotkey_ccw_left, MOD_CONTROL | MOD_ALT | MOD_NOREPEAT, VK_LEFT) != 0) {
        debug("HK Ctrl+Alt+Left (CCW): OK", .{});
    } else {
        err_ccw = GetLastError();
        debug("HK Ctrl+Alt+Left (CCW): FAILED err={d}", .{err_ccw});
    }

    switch (logic.hotkeyOutcome(err_cw, err_ccw)) {
        .all => {},
        .cw_missing => showMessage(W("Ctrl+Alt+Right is used by another program, so only Ctrl+Alt+Left (counterclockwise) works.").ptr, MB_ICONWARNING),
        .ccw_missing => showMessage(W("Ctrl+Alt+Left is used by another program, so only Ctrl+Alt+Right (clockwise) works.").ptr, MB_ICONWARNING),
        .none_taken => {
            debug("ALL HOTKEYS TAKEN", .{});
            showError(W(hotkeys_taken_text).ptr);
            removeTrayIcon();
            logClose();
            return;
        },
        .none_other => {
            debug("ALL HOTKEYS FAILED", .{});
            showHotkeyError(if (err_cw != 0) err_cw else err_ccw);
            removeTrayIcon();
            logClose();
            return;
        },
    }

    g_hWnd = hWnd;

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
                if (logic.directionForHotkey(id)) |dir| {
                    debug("-> rotate {s}", .{@tagName(dir)});
                    rotateDisplay(dir);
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
    _ = UnregisterHotKey(hWnd, logic.hotkey_cw_right);
    _ = UnregisterHotKey(hWnd, logic.hotkey_ccw_left);
    debug("=== ScreenRotate END ===", .{});
    logClose();
}

// ── Tests ────────────────────────────────────────────────────────
// Layout checks against the Windows SDK (x64). The orientation and monitor
// decisions are tested in logic.zig.

const expectEqual = std.testing.expectEqual;

test "DEVMODEW matches wingdi.h" {
    try expectEqual(220, @sizeOf(DEVMODEW));
    try expectEqual(68, @offsetOf(DEVMODEW, "size"));
    try expectEqual(72, @offsetOf(DEVMODEW, "fields"));
    try expectEqual(76, @offsetOf(DEVMODEW, "u"));
    try expectEqual(84, @offsetOf(DEVMODEW, "u") + @offsetOf(DevModeDisplay, "display_orientation"));
    try expectEqual(168, @offsetOf(DEVMODEW, "bits_per_pel"));
    try expectEqual(172, @offsetOf(DEVMODEW, "pels_width"));
    try expectEqual(176, @offsetOf(DEVMODEW, "pels_height"));
    try expectEqual(184, @offsetOf(DEVMODEW, "display_frequency"));
}

test "DISPLAYCONFIG structures match wingdi.h" {
    try expectEqual(8, @sizeOf(LUUID));
    try expectEqual(8, @sizeOf(DISPLAYCONFIG_2DREGION));
    try expectEqual(8, @sizeOf(DISPLAYCONFIG_RATIONAL));
    try expectEqual(48, @sizeOf(DISPLAYCONFIG_VIDEO_SIGNAL_INFO));
    try expectEqual(48, @sizeOf(DISPLAYCONFIG_TARGET_MODE));
    try expectEqual(20, @sizeOf(DISPLAYCONFIG_SOURCE_MODE));
    try expectEqual(12, @offsetOf(DISPLAYCONFIG_SOURCE_MODE, "position"));
    try expectEqual(64, @sizeOf(DISPLAYCONFIG_MODE_INFO));
    try expectEqual(16, @offsetOf(DISPLAYCONFIG_MODE_INFO, "u"));
    try expectEqual(20, @sizeOf(DISPLAYCONFIG_PATH_SOURCE_INFO));
    try expectEqual(12, @offsetOf(DISPLAYCONFIG_PATH_SOURCE_INFO, "modeInfoIdx"));
    try expectEqual(48, @sizeOf(DISPLAYCONFIG_PATH_TARGET_INFO));
    try expectEqual(12, @offsetOf(DISPLAYCONFIG_PATH_TARGET_INFO, "modeInfoIdx"));
    try expectEqual(20, @offsetOf(DISPLAYCONFIG_PATH_TARGET_INFO, "rotation"));
    try expectEqual(72, @sizeOf(DISPLAYCONFIG_PATH_INFO));
    try expectEqual(20, @offsetOf(DISPLAYCONFIG_PATH_INFO, "targetInfo"));
    try expectEqual(68, @offsetOf(DISPLAYCONFIG_PATH_INFO, "flags"));
}

test "window and message structures match winuser.h" {
    try expectEqual(8, @sizeOf(POINT));
    try expectEqual(8, @sizeOf(POINTL));
    try expectEqual(16, @sizeOf(RECT));
    try expectEqual(48, @sizeOf(MSG));
    try expectEqual(80, @sizeOf(WNDCLASSEXW));
}

test "NOTIFYICONDATAW matches shellapi.h" {
    try expectEqual(16, @sizeOf(GUID));
    try expectEqual(976, @sizeOf(NOTIFYICONDATAW));
    try expectEqual(8, @offsetOf(NOTIFYICONDATAW, "hWnd"));
    try expectEqual(16, @offsetOf(NOTIFYICONDATAW, "uID"));
    try expectEqual(20, @offsetOf(NOTIFYICONDATAW, "uFlags"));
    try expectEqual(24, @offsetOf(NOTIFYICONDATAW, "uCallbackMessage"));
    try expectEqual(32, @offsetOf(NOTIFYICONDATAW, "hIcon"));
    try expectEqual(40, @offsetOf(NOTIFYICONDATAW, "szTip"));
    try expectEqual(128, @sizeOf(@FieldType(NOTIFYICONDATAW, "szTip")) / @sizeOf(WCHAR));
    try expectEqual(296, @offsetOf(NOTIFYICONDATAW, "dwState"));
    try expectEqual(300, @offsetOf(NOTIFYICONDATAW, "dwStateMask"));
    try expectEqual(304, @offsetOf(NOTIFYICONDATAW, "szInfo"));
    try expectEqual(256, @sizeOf(@FieldType(NOTIFYICONDATAW, "szInfo")) / @sizeOf(WCHAR));
    try expectEqual(816, @offsetOf(NOTIFYICONDATAW, "u"));
    try expectEqual(4, @sizeOf(NotifyIconTimeoutUnion));
    try expectEqual(820, @offsetOf(NOTIFYICONDATAW, "szInfoTitle"));
    try expectEqual(64, @sizeOf(@FieldType(NOTIFYICONDATAW, "szInfoTitle")) / @sizeOf(WCHAR));
    try expectEqual(948, @offsetOf(NOTIFYICONDATAW, "dwInfoFlags"));
    try expectEqual(952, @offsetOf(NOTIFYICONDATAW, "guidItem"));
    try expectEqual(968, @offsetOf(NOTIFYICONDATAW, "hBalloonIcon"));
}

fn testTargetPath(adapter_low: u32, adapter_high: i32, id: u32, available: bool) DISPLAYCONFIG_PATH_INFO {
    var path = std.mem.zeroes(DISPLAYCONFIG_PATH_INFO);
    path.targetInfo.adapterId = .{ .LowPart = adapter_low, .HighPart = adapter_high };
    path.targetInfo.id = id;
    path.targetInfo.targetAvailable = @intFromBool(available);
    return path;
}

test "countConnectedTargets counts each connected target once" {
    try expectEqual(0, countConnectedTargets(&.{}));
    // One monitor listed for two sources counts once.
    try expectEqual(1, countConnectedTargets(&.{ testTargetPath(1, 0, 10, true), testTargetPath(1, 0, 10, true) }));
    // A target that is not available is not connected.
    try expectEqual(1, countConnectedTargets(&.{ testTargetPath(1, 0, 10, true), testTargetPath(1, 0, 11, false), testTargetPath(1, 0, 10, true) }));
    // The same target id on another adapter (low or high part) is another monitor.
    try expectEqual(3, countConnectedTargets(&.{ testTargetPath(1, 0, 10, true), testTargetPath(2, 0, 10, true), testTargetPath(1, -1, 10, true) }));
    // An unavailable listing of a target does not hide its available one.
    try expectEqual(1, countConnectedTargets(&.{ testTargetPath(1, 0, 10, false), testTargetPath(1, 0, 10, true) }));
}

test "pathDesktopRect reads positions and sizes from the mode array" {
    var modes = std.mem.zeroes([3]DISPLAYCONFIG_MODE_INFO);
    // modes[0]: source at (-1920, 40), 1920x1080; modes[1]: target active size 1080x1920.
    modes[0].infoType = logic.mode_info_source;
    modes[0].u.sourceMode = .{ .width = 1920, .height = 1080, .pixelFormat = 0, .position = .{ .x = -1920, .y = 40 } };
    modes[1].infoType = logic.mode_info_target;
    modes[1].u.targetMode.targetVideoSignalInfo.activeSize = .{ .cx = 1080, .cy = 1920 };
    modes[2].infoType = logic.mode_info_source;

    var path = std.mem.zeroes(DISPLAYCONFIG_PATH_INFO);
    path.flags = logic.path_active;
    path.sourceInfo.modeInfoIdx = 0;
    path.targetInfo.modeInfoIdx = 1;
    try expectEqual(@as(?logic.Rect, .{ .left = -1920, .top = 40, .right = -840, .bottom = 1960 }), pathDesktopRect(&path, &modes));

    // No target mode: the source size.
    path.targetInfo.modeInfoIdx = logic.mode_idx_invalid;
    try expectEqual(@as(?logic.Rect, .{ .left = -1920, .top = 40, .right = 0, .bottom = 1120 }), pathDesktopRect(&path, &modes));

    // A target index that points at a source mode, or past the array, is no target.
    path.targetInfo.modeInfoIdx = 2;
    try expectEqual(@as(?logic.Rect, .{ .left = -1920, .top = 40, .right = 0, .bottom = 1120 }), pathDesktopRect(&path, &modes));
    path.targetInfo.modeInfoIdx = 3;
    try expectEqual(@as(?logic.Rect, .{ .left = -1920, .top = 40, .right = 0, .bottom = 1120 }), pathDesktopRect(&path, &modes));

    // The source index must name a source mode; an inactive path is skipped.
    path.sourceInfo.modeInfoIdx = 1;
    try expectEqual(@as(?logic.Rect, null), pathDesktopRect(&path, &modes));
    path.sourceInfo.modeInfoIdx = 0;
    path.flags = 0;
    try expectEqual(@as(?logic.Rect, null), pathDesktopRect(&path, &modes));
}
