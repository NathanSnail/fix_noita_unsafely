const ffi = @import("ffi.zig");
const SDL = ffi.SDL;
const api = &ffi.SDL_api;

var sdl_window: ?*SDL.SDL_Window = null;

pub fn getSDLWindow() *SDL.SDL_Window {
    if (sdl_window) |window| return window;

    for (0..0x1000) |id| { // kinda hacky
        if (api.getWindowFromID(id)) |window| {
            sdl_window = window;
            return window;
        }
    }

    unreachable; // there must be a game window
}

pub fn isWindowFocused() bool {
    const flags = api.getWindowFlags(getSDLWindow());
    return (flags & SDL.SDL_WINDOW_INPUT_FOCUS != 0) and (flags & SDL.SDL_WINDOW_MOUSE_FOCUS != 0);
}
