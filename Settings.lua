-- Title: Skill Helper
-- Author: JerichoHM, LownIgnitus
-- Desc: Saved settings defaults, the slash command and the toggles behind them

local addonName, ns = ...

SLASH_SKILLHELPER1, SLASH_SKILLHELPER2, SLASH_SKILLHELPER3, SLASH_SKILLHELPER4 = '/SHelper', '/shelper', '/Skillhelper', '/skillhelper'

-- Every chat message goes through here, prefixed with the addon's name.
-- print writes to DEFAULT_CHAT_FRAME, the player's main chat window,
-- which is not always ChatFrame1.
function ns.print(msg)
	print("|cff71C671Skill Helper:|r " .. msg)
end

-- Default saved settings. File scope so ns.reset and the options page
-- can read them.
ns.defaults = {
	["colors"] = {
		["full"] = 1,
		["half"] = 0.5,
		["maxr"] = 62/255,
		["maxg"] = 105/255,
		["maxb"] = 1,
		["baser"] = 0,
		["baseg"] = 0.7,
		["baseb"] = 0,
	},
	["options"] = {
		["shscale"] = 1,
		["shalpha"] = 0,
		["shMouseOver"] = false,
		["shHidden"] = false,
		["shPrim1"] = true,
		["shPrim2"] = true,
		["shArch"] = true,
		["shFish"] = true,
		["shCook"] = true,
		["shRev"] = false,
		-- The window's layout, "legacy" or "modern".
		["layout"] = "legacy",
		-- Modern's direction, "horizontal" (a row) or "vertical" (a
		-- column). Legacy ignores it.
		["orientation"] = "horizontal",
		-- Where Modern's spell icons sit: on the first side (above a row,
		-- right of a column) or the opposite one, shifted toward the next
		-- ring (after) or the previous one (before). "after", "before",
		-- "oppositeAfter" or "oppositeBefore". Legacy ignores it.
		["spellPosition"] = "after",
	},
	-- Pinned tiers, keyed by profession ID (the skillLine of
	-- GetProfessionInfo), each the skill line ID of the tier its bar
	-- shows. A profession with no entry shows Auto, the highest tier
	-- learned.
	["tiers"] = {},
	-- The window's position: its point, the point of UIParent it is
	-- anchored to, and the offset between them.
	["position"] = {
		["point"] = "CENTER",
		["relativePoint"] = "CENTER",
		["x"] = 0,
		["y"] = 0,
	},
}

-- Copy every key of src into dst where dst lacks it or holds another
-- type, recursing into tables. Creates dst when it is not a table, so
-- ns.svCheck(ns.defaults, nil) returns a fresh deep copy of the defaults.
-- Keys in dst that src lacks are removed, so saved settings hold only
-- the current ones: every new setting needs an entry in ns.defaults, or
-- the next login erases it. An empty table in src holds free-form saved
-- data, such as the pinned tiers, so its saved contents are kept as
-- they are.
function ns.svCheck(src, dst)
	if type(src) ~= "table" then return {} end
	if type(dst) ~= "table" then dst = {} end
	-- Clearing a field during pairs is allowed; adding one is not.
	for k in pairs(dst) do
		if src[k] == nil then
			dst[k] = nil
		end
	end
	for k, v in pairs(src) do
		if type(v) == "table" and next(v) == nil then
			if type(dst[k]) ~= "table" then
				dst[k] = {}
			end
		elseif type(v) == "table" then
			dst[k] = ns.svCheck(v,dst[k])
		elseif type(v) ~= type(dst[k]) then
			dst[k] = v
		end
	end
	return dst
end

function SlashCmdList.SKILLHELPER(msg, Editbox)
	if msg == "toggle" then
		ns.toggle()
	elseif msg == "options" then
		ns.option()
	elseif msg == "info" then
		ns.info()
	elseif msg == "test" then
		ns.updateData()
	elseif msg == "tiers" then
		ns.printTiers()
	else
		ns.print("Type /shelper followed by:")
		print("  |cffffd100toggle|r: show or hide the window")
		print("  |cffffd100options|r: open the options page")
		print("  |cffffd100info|r: show the version and authors")
	end
end

-- Shows or hides the window through its setting on the options page, so
-- the page's checkbox always matches.
function ns.toggle()
	local shown = not ns.settings.shown:GetValue()
	ns.settings.shown:SetValue(shown)
	if shown then
		ns.print("Window |cff00ff00visible|r!")
	else
		ns.print("Window |cffff0000hidden|r!")
	end
end

-- Centers the window and sets every bar back to Auto. The options page's
-- Defaults button covers the other settings. Both tables are changed in
-- place: the page's settings are bound to shSettings.options, so
-- shSettings itself must never be replaced. The window holds secure
-- buttons, so it can't move in combat.
function ns.reset()
	if InCombatLockdown() then
		ns.print("Can't reset in combat.")
		return
	end
	for k, v in pairs(ns.defaults.position) do
		shSettings.position[k] = v
	end
	wipe(shSettings.tiers)
	ns.applyPosition()
	ns.updateData()
	ns.print("Window position and tier choices reset.")
end

function ns.info()
	ns.print("Version " .. C_AddOns.GetAddOnMetadata(addonName, "Version") .. ", by " .. C_AddOns.GetAddOnMetadata(addonName, "Author"))
end
