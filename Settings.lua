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

-- Default saved settings. File scope so ns.reset can rebuild from them.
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
		["shLock"] = true,
		["shMouseOver"] = false,
		["shHidden"] = false,
		["shPrim1"] = true,
		["shPrim2"] = true,
		["shArch"] = true,
		["shFish"] = true,
		["shCook"] = true,
		["shRev"] = false,
		-- The window's layout. "legacy" is the only one for now.
		["layout"] = "legacy",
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
	elseif msg == "lock" then
		ns.locker()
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
		print("  |cffffd100lock|r: lock or unlock the window's position")
		print("  |cffffd100options|r: open the options page")
		print("  |cffffd100info|r: show the version and authors")
	end
end

function ns.toggle()
	-- true for it is hidden and false for it isn't hidden
	if shSettings.options.shHidden == false then
		ns.frame:Hide()
		ns.print("Window |cffff0000hidden|r!")
		shSettings.options.shHidden = true
	elseif shSettings.options.shHidden == true then
		ns.frame:Show()
		ns.print("Window |cff00ff00visible|r!")
		shSettings.options.shHidden = false
	end
end

-- Shows or hides one profession bar. key is the bar's setting in
-- shSettings.options, true while the bar is shown. Its options checkbox,
-- ns.optionChecks[key .. "Opt"], reads "Hide", so it is checked while
-- the bar is hidden.
function ns.toggleBar(key, label)
	local shown = not shSettings.options[key]
	shSettings.options[key] = shown
	if shown then
		ns.print(label .. " bar |cff00ff00visible|r!")
	else
		ns.print(label .. " bar |cffff0000hidden|r!")
	end
	ns.optionChecks[key .. "Opt"]:SetChecked(not shown)
	ns.updateData()
end

function ns.revToggle()
	if shSettings.options.shRev == true then
		shSettings.options.shRev = false
		ns.print("Bars aligned left.")
		ns.updateData();
	else
		shSettings.options.shRev = true
		ns.print("Bars aligned right.")
		ns.updateData();
	end
end

function ns.locker()
	-- Remember shLock is backwards. true for unlocked and false for locked
	if shSettings.options.shLock == true then
		shSettings.options.shLock = false
		ns.lockButton:SetChecked(false)
		ns.frame:EnableMouse(false)
		ns.print("Window |cffff0000locked|r!")
	elseif shSettings.options.shLock == false then
		shSettings.options.shLock = true
		ns.lockButton:SetChecked(true)
		ns.frame:EnableMouse(true)
		ns.print("Window |cff00ff00unlocked|r!")
	end
end

function ns.reset()
	shSettings = ns.svCheck(ns.defaults, nil)
	ns.applyPosition()
	ns.print("Settings reset. Reload your UI to apply every setting.")
end

function ns.info()
	ns.print("Version " .. C_AddOns.GetAddOnMetadata(addonName, "Version") .. ", by " .. C_AddOns.GetAddOnMetadata(addonName, "Author"))
end
