-- luacheck configuration for the mod's UI addons (mod/ui/*.lua), run from the project root:
--   luacheck mod/ui
-- The game runs LuaJIT (Lua 5.1); its UI API is made of globals defined by the game's own addons.
std = "luajit"
max_line_length = 120

-- Game globals the mod only reads. Add a name here when a new one is used, after checking it in the game's ui/ files.
read_globals = {
	"AddUITriggeredEvent", "Color", "ConvertIDTo64Bit", "ConvertMoneyString", "ConvertStringTo64Bit",
	"ConvertStringToLuaID", "ConvertTimeString", "DebugError", "GetComponentData", "GetPlayerMoney", "Menus",
	"RegisterEvent",
	-- Helper.getLimitedWareAmount and table.sort are temporarily wrapped while a game function runs (see the header of mod/ui/arck_training.lua)
	Helper = { other_fields = true, fields = { getLimitedWareAmount = { read_only = false } } },
	table = { fields = { sort = { read_only = false } } },
}

-- Game globals the mod temporarily replaces (wrapped, then restored) while a game function runs.
globals = { "GetNPCs", "GetWareData", "ReadText" }
