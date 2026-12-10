-- Title: Skill Helper
-- Author: JerichoHM, LownIgnitus
-- Desc: Loads the saved settings, builds the UI on ADDON_LOADED and handles events

-- WoW passes every file listed in the TOC the addon's folder name and one
-- private table (ns) shared by all of those files.
local addonName, ns = ...

-- RegisterEvent table
ns.eventFrame = CreateFrame("Frame");
ns.eventFrame:RegisterEvent("ADDON_LOADED");
ns.eventFrame:RegisterEvent("SKILL_LINES_CHANGED")
ns.eventFrame:SetScript("OnEvent", function(self, event, ...)
	ns.eventFrame[event](self, ...);
end);

function ns.eventFrame:ADDON_LOADED(AddOn)
--	print(AddOn)
	if AddOn ~= addonName then
		return -- not Skill Helper
	end

	-- Unregister ADDON_LOADED, reduce cpu lag
	ns.eventFrame:UnregisterEvent("ADDON_LOADED")
	
	-- Before 7.0 the layout was shNewLayout, true for the new layout and
	-- false for the old one. Both are now Legacy. A saved shNewLayout marks
	-- a character from before 7.0, so it keeps Legacy even if a later
	-- default changes. ns.svCheck then removes shNewLayout, which has no
	-- default.
	if shSettings and shSettings.options and shSettings.options.shNewLayout ~= nil then
		shSettings.options.layout = "legacy"
	end
	shSettings = ns.svCheck(ns.defaults, shSettings)

-- Initialize Main Frame
	ns.mainFrame()

--	print("Unregister")
	ns.optionsInit();
	ns.initialize();
end

function ns.eventFrame:SKILL_LINES_CHANGED()
	ns.updateData()
end

-- Registered only while an update is waiting on combat to end.
function ns.eventFrame:PLAYER_REGEN_ENABLED()
	ns.eventFrame:UnregisterEvent("PLAYER_REGEN_ENABLED")
	ns.updateData()
end
