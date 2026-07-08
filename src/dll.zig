const ffi = @import("ffi.zig");
const globals = @import("globals.zig");
const std = @import("std");
const sdl = @import("sdl.zig");

export fn load() callconv(.c) void {
    ffi.load() catch unreachable;
}

export fn setPause(paused: globals.PauseBitFlags) callconv(.c) void {
    globals.set_pause(paused) catch std.debug.print("Game global not found!", .{});
}

export fn getPause() callconv(.c) globals.PauseBitFlags {
    return globals.get_pause() catch {
        std.debug.print("Game global not found!", .{});
        return @bitCast(@as(i32, -1));
    };
}

export fn isWindowFocused() callconv(.c) bool {
    return sdl.isWindowFocused();
}

export fn testCallback() callconv(.c) i32 {
    return 1;
}
