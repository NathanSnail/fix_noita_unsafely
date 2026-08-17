---@diagnostic disable: missing-global-doc
local ffi = dofile_once("mods/fix_noita_unsafely/files/ffi.lua") ---@type ffi

---@param id string
---@return boolean
local function setting_enabled(id)
	return ModSettingGet("fix_noita_unsafely." .. id) == true
end

---@class Config
local config = {
	pause_on_lost_focus = true,
}

local function refresh_config()
	for k, _ in pairs(config) do
		print(k, tostring(setting_enabled(k)))
		config[k] = setting_enabled(k)
	end
end

refresh_config()

local unfocused_pause = false

---@type OnWorldPreUpdate
function OnWorldPreUpdate()
	if config.pause_on_lost_focus and not ffi.is_window_focused() then -- if this ever fires then pause on unfocus broke
		ffi.set_pause(ffi.pause_bits.PAUSED) -- ideally we'd also set the unfocused global here
		unfocused_pause = true
	end
end

---@type OnPausePreUpdate
function OnPausePreUpdate()
	-- if unfocused_pause then we definitely paused and not the game
	if config.pause_on_lost_focus and unfocused_pause and ffi.is_window_focused() then
		ffi.set_pause(ffi.pause_bits.NONE)
		unfocused_pause = false
	end
end

---@type OnPausedChanged
---@diagnostic disable-next-line: unused-local
function OnPausedChanged(paused)
	refresh_config()
end
