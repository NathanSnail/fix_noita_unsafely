const ffi = @import("ffi.zig");
const std = @import("std");

pub const GameGlobal = extern struct {
    frame: u32,
    _pad: [0x44]u8,
    paused: *PauseBitFlags,
};

pub const PauseBitFlags = packed struct(u32) {
    unused: bool,
    picking_item: bool,
    pause_menu: bool,
    options_menu: bool,
    replay: bool,
    _pad: u27,
};

var game_global: ?*GameGlobal = null;
pub fn getGameGlobal() !*GameGlobal {
    return game_global orelse {
        const match = ffi.findPattern(ffi.fn_range, &[_]?u8{
            0xa1, null, null, null, null, // load game global
            0x85, 0xc0, 0x75, 0x3e, 0x68,
            0xa0, 0x01, 0x00, 0x00,
            0xff, null, null, null, null, // call
            0x00, 0x83, 0xc4, 0x04, 0x89,
            0x45, 0xf0, 0xc7, 0x45, 0xfc,
            0x00, 0x00, 0x00, 0x00, 0x85,
            0xc0, 0x74, 0x1b, 0x8b, 0xc8,
        }) orelse return error.NoGameGlobal;
        const gg: **GameGlobal = @ptrFromInt(std.mem.readInt(u32, match[1..5], .little));
        game_global = gg.*;
        return gg.*;
    };
}

pub fn set_pause(paused: PauseBitFlags) !void {
    const gg = try getGameGlobal();
    gg.paused.* = paused;
}

pub fn get_pause() !PauseBitFlags {
    const gg = try getGameGlobal();
    return gg.paused.*;
}
