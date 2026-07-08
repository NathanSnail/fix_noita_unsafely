local ffi = dofile_once("mods/fix_noita_unsafely/files/ffi.lua") ---@type ffi

---@diagnostic disable-next-line: missing-global-doc
function OnWorldPreUpdate()
	print(ffi.test())
end
