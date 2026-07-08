---@class ffi
local M = {}
local ffi = require "ffi"

local dll = ffi.load("mods/fix_noita_unsafely/zig-out/bin/fix_noita_unsafely.dll")
ffi.cdef [[
int32_t testCallback();
void load();
void setPause(uint32_t paused);
uint32_t getPause();
bool isWindowFocused();
]]
dll.load()

M.pause_bits = {
	NONE = 0x0,
	UNUSED = 0x1,
	ITEM_PICKED = 0x2,
	PAUSED = 0x4,
	OPTIONS = 0x8,
	REPLAY = 0x16,
}

---@return integer
function M.test()
	return dll.testCallback()
end

---@param paused integer
function M.set_pause(paused)
	dll.setPause(paused)
end

---@return integer
function M.get_pause()
	return dll.getPause()
end

---@return integer
function M.is_window_focused()
	return dll.isWindowFocused()
end

return M
