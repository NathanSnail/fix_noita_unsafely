local ffi = dofile_once("mods/fix_noita_unsafely/files/ffi.lua") ---@type ffi
local unfocused_pause = false

---@diagnostic disable-next-line: missing-global-doc
function OnWorldPreUpdate()
	if not ffi.is_window_focused() then -- if this ever fires then pause on unfocus broke
		ffi.set_pause(ffi.pause_bits.PAUSED) -- ideally we'd also set the unfocused global here
		unfocused_pause = true
	end
end

---@diagnostic disable-next-line: missing-global-doc
function OnPausePreUpdate()
	-- if unfocused_pause then we definitely paused and not the game
	if unfocused_pause and ffi.is_window_focused() then
		ffi.set_pause(ffi.pause_bits.NONE)
		unfocused_pause = false
	end
end
