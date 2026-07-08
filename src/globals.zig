const ffi = @import("ffi.zig");
const std = @import("std");
const pattern = @import("pattern.zig");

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
        const pattern_data = comptime pattern.assemblyPattern(
            \\      00439bd5 a1 cc 16      MOV       EAX,[GameGlobal]                           .game_global
            \\               22 01
            \\      00439bda 85 c0         TEST      EAX,EAX
            \\      00439bdc 75 3e         JNZ       LAB_00439c1c
            \\      00439bde 68 a0 01      PUSH      0x1a0
            \\               00 00
            \\      00439be3 ff 15 00      CALL      dword ptr [->MSVCR120.DLL::operator_new]   = 00d4e04a
            \\               55 f0 00
            \\      00439be9 83 c4 04      ADD       ESP,0x4
            \\      00439bec 89 45 f0      MOV       dword ptr [EBP + local_14],EAX
            \\      00439bef c7 45 fc      MOV       dword ptr [EBP + local_8],0x0
            \\               00 00 00 
            \\               00
            \\      00439bf6 85 c0         TEST      EAX,EAX
            \\      00439bf8 74 1b         JZ        LAB_00439c15
            \\      00439bfa 8b c8         MOV       ECX,EAX
        );
        const match = pattern_data.findPattern(ffi.fn_range) orelse return error.NoGameGlobal;
        const data = pattern_data.extractValues(
            match,
            &.{.{ "game_global", *GameGlobal }},
        ) catch |err| switch (err) {
            error.InvalidOffset => unreachable, // should never happen because we know the pattern is correct
        };
        game_global = data.game_global.*;
        return data.game_global.*;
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
