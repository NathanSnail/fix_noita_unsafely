---@diagnostic disable: missing-global-doc
dofile("data/scripts/lib/mod_settings.lua")

local mod_id = "fix_noita_unsafely" -- This should match the name of your mod's folder.

---@class (exact) Fix
---@field name string
---@field description string
---@field default boolean?

---@type table<string, Fix>
local fixes = {
	pause_on_lost_focus = {
		name = "Fix pause on lost focus",
		description = "Force the game to pause when unfocused",
	},
}

---@diagnostic disable-next-line: lowercase-global
mod_settings_version = 1 -- This is a magic global that can be used to migrate settings to new mod versions. call mod_settings_get_version() before mod_settings_update() to get the old value.
local mod_settings = {}
for id, fix in pairs(fixes) do
	if fix.default == nil then fix.default = true end
	table.insert(mod_settings, {
		id = id,
		ui_name = fix.name,
		ui_description = fix.description,
		value_default = fix.default,
		---@diagnostic disable-next-line: undefined-global
		scope = MOD_SETTING_SCOPE_RUNTIME,
	})
end

-- This function is called to ensure the correct setting values are visible to the game. your mod's settings don't work if you don't have a function like this defined in settings.lua.
function ModSettingsUpdate(init_scope)
	---@diagnostic disable-next-line: undefined-global, unused-local
	local old_version = mod_settings_get_version(mod_id) -- This can be used to migrate some settings between mod versions.
	---@diagnostic disable-next-line: undefined-global
	mod_settings_update(mod_id, mod_settings, init_scope)
end

-- This function should return the number of visible setting UI elements.
-- Your mod's settings wont be visible in the mod settings menu if this function isn't defined correctly.
-- If your mod changes the displayed settings dynamically, you might need to implement custom logic for this function.
function ModSettingsGuiCount()
	---@diagnostic disable-next-line: undefined-global
	return mod_settings_gui_count(mod_id, mod_settings)
end

-- This function is called to display the settings UI for this mod. your mod's settings wont be visible in the mod settings menu if this function isn't defined correctly.
function ModSettingsGui(gui, in_main_menu)
	---@diagnostic disable-next-line: undefined-global
	mod_settings_gui(mod_id, mod_settings, gui, in_main_menu)
end
