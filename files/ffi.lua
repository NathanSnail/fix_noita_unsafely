---@class ffi
local M = {}
local ffi = require "ffi"

local dll = ffi.load("mods/fix_noita_unsafely/zig-out/bin/fix_noita_unsafely.dll")
ffi.cdef [[
int32_t test_callback();
]]

---@return integer
function M.test()
	return dll.test_callback()
end

return M
