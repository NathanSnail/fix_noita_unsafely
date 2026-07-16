const std = @import("std");
const pattern_parser = @import("pattern.zig");
const windows = std.os.windows;
extern "kernel32" fn GetModuleHandleW(lpModuleName: ?[*:0]const u16) callconv(.winapi) ?windows.HMODULE;
extern "kernel32" fn VirtualProtect(
    lpAddress: *anyopaque,
    dwSize: usize,
    flNewProtect: windows.DWORD,
    lpflOldProtect: *windows.DWORD,
) callconv(.winapi) windows.BOOL;
extern "kernel32" fn GetProcAddress(
    hModule: windows.HMODULE,
    lpProcName: [*:0]const u8,
) callconv(.winapi) ?*anyopaque;

pub const Range = struct {
    start: usize,
    end: usize,
    pub fn size(self: Range) usize {
        return self.end - self.start;
    }
};
pub const Pattern = pattern_parser.Pattern;

pub const assumed_start = 0x00400000;
pub const fn_range = Range{ .start = 0x00401000, .end = 0x00f05000 }; // these are just approx correct, we don't need better
pub const data_range = Range{ .start = 0x00f05000, .end = 0x0122e000 };

pub fn asPointer(address: usize) [*]u8 {
    return getBaseAddr() + address - assumed_start;
}

var base_addr: ?[*]u8 = null;

/// You need this because of ASLR
fn getBaseAddr() [*]u8 {
    if (base_addr) |addr| return addr;

    const addr = @as(?[*]u8, @ptrCast(GetModuleHandleW(null))) orelse unreachable; // program can't be unloaded

    base_addr = addr;
    return addr;
}

var sdl_handle: ?windows.HMODULE = null;

fn getSDL2Handle() windows.HMODULE {
    if (sdl_handle) |addr| return addr;

    const addr = GetModuleHandleW(
        std.unicode.utf8ToUtf16LeStringLiteral("SDL2.dll"),
    ) orelse unreachable; // SDL2 is loaded before us

    sdl_handle = addr;
    return addr;
}

fn makeRegionUnprotected(range: Range) !void {
    var old_protect: windows.DWORD = undefined; // we are supposed to restore the protection but thats annoying
    const result = VirtualProtect(
        asPointer(range.start),
        range.size(),
        0x40, // RWX protection
        &old_protect,
    );
    if (result == .FALSE) {
        return error.VirtualProtectFailed;
    }
}

pub fn unprotectMemory() !void {
    try makeRegionUnprotected(fn_range);
    try makeRegionUnprotected(data_range);
}

pub const SDL = @cImport({
    @cInclude("SDL.h");
});

const SDLApi = struct {
    getWindowFromID: @TypeOf(&SDL.SDL_GetWindowFromID),
    getWindowSize: @TypeOf(&SDL.SDL_GetWindowSize),
    getWindowFlags: @TypeOf(&SDL.SDL_GetWindowFlags),
};

pub var SDL_api: SDLApi = undefined;

pub fn bindSDL() !void {
    SDL_api.getWindowFromID = @ptrCast(GetProcAddress(getSDL2Handle(), "SDL_GetWindowFromID") orelse return error.SDLBindingFailure);
    SDL_api.getWindowSize = @ptrCast(GetProcAddress(getSDL2Handle(), "SDL_GetWindowSize") orelse return error.SDLBindingFailure);
    SDL_api.getWindowFlags = @ptrCast(GetProcAddress(getSDL2Handle(), "SDL_GetWindowFlags") orelse return error.SDLBindingFailure);
}

pub fn load() !void {
    try unprotectMemory();
    try bindSDL();
}
