local ffi = dofile_once("mods/fix_noita_unsafely/files/ffi.lua") ---@type ffi

---@diagnostic disable-next-line: missing-global-doc
function OnWorldPreUpdate()
	if not ffi.is_window_focused() then -- if this ever fires then pause on unfocus broke
		ffi.set_pause(ffi.pause_bits.PAUSED) -- ideally we'd also set the unfocused global here
	end
end
