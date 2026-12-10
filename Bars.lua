-- Title: Skill Helper
-- Author: JerichoHM, LownIgnitus
-- Desc: Draws, updates and clears the profession bars and their buttons

local addonName, ns = ...

-- Frames Table
local bars = {}

-- Shows a bar's tooltip: the profession, the tier the bar shows with its
-- level, and a red line when the newest tier isn't trained.
local function barTooltip(bar)
	GameTooltip:SetOwner(bar, "ANCHOR_TOP")
	GameTooltip:ClearLines()
	GameTooltip:AddLine(bar.profName)
	if bar.tierName then
		GameTooltip:AddLine(bar.tierName .. ": " .. bar.levelText, 1, 1, 1)
	else
		GameTooltip:AddLine(bar.levelText, 1, 1, 1)
	end
	if bar.tierName then
		GameTooltip:AddLine(bar.pinned and "Pinned" or "Auto: the highest tier learned", 0.7, 0.7, 0.7)
	end
	if bar.newTierName then
		GameTooltip:AddLine(bar.newTierName .. " is not trained", 1, 0.3, 0.3)
	end
	GameTooltip:Show()
end

-- The red "!" as text, for the tier menu: the QuestNormal atlas at 14
-- high, keeping its shape, tinted like the bar's alert. Text can't turn
-- the atlas gray first, so its red may look a little warmer. Built on
-- first use, once the atlas data is surely loaded.
local alertMarkup
local function getAlertMarkup()
	if not alertMarkup then
		local info = C_Texture.GetAtlasInfo("QuestNormal")
		local width = math.floor(info.width * 14 / info.height + 0.5)
		alertMarkup = CreateAtlasMarkup("QuestNormal", width, 14, 0, 0, 255, 77, 77)
	end
	return alertMarkup
end

-- Opens a bar's tier menu on right-click: Auto first, then every tier
-- newest first with its level, untrained tiers marked with the red "!".
-- Picking an entry pins that tier, or unpins for Auto, and redraws. In
-- combat the pin saves and the redraw waits for combat to end, as
-- ns.updateData does. A profession without tiers, such as Archaeology,
-- has no menu.
local function openTierMenu(bar)
	local skillLine = bar.skillLine
	local tiers = ns.getTiers(skillLine)
	if #tiers == 0 then
		return
	end
	local auto = ns.getAutoTier(tiers)

	-- A radio's data is the tier ID it pins, or 0 for Auto. The selected
	-- radio is the tier the bar shows, so a pin that no longer matches a
	-- tier shows Auto selected, as the bar does.
	local function isSelected(id)
		local shown, pinned = ns.getShownTier(skillLine, tiers)
		return (pinned and shown.id or 0) == id
	end
	local function setSelected(id)
		if id == 0 then
			shSettings.tiers[skillLine] = nil
		else
			shSettings.tiers[skillLine] = id
		end
		ns.updateData()
		return MenuResponse.Close
	end

	MenuUtil.CreateContextMenu(bar, function(owner, root)
		root:CreateTitle(bar.profName)
		local autoText = "Auto"
		if auto then
			autoText = "Auto (" .. auto.name .. ")"
		end
		root:CreateRadio(autoText, isSelected, setSelected, 0)
		root:CreateDivider()
		for _, tier in ipairs(tiers) do
			local text
			if tier.trained then
				text = format("%s: %d/%d", tier.name, tier.rank + tier.modifier, tier.max)
			else
				text = tier.name .. " " .. getAlertMarkup()
			end
			root:CreateRadio(text, isSelected, setSelected, tier.id)
		end
	end)
end

-- The tier the last profession button click asked the window for,
-- { skillLine, tierID }, until the window's next SetTab.
local pendingTier

-- Hooks the professions frame once it exists. hooksecurefunc runs our
-- function after Blizzard's and leaves Blizzard's untouched.
local frameHooked = false
local function hookProfessionsFrame()
	if frameHooked then
		return
	end
	frameHooked = true

	-- The filter's reset button (the X) shows when the filters differ
	-- from the defaults, the newest learned tier among them, but the
	-- frame only rechecks it on a change of profession, not of tier
	-- (Blizzard_ProfessionsFrame.lua:236-241). Opening on another tier
	-- would leave the X from the last tier, so recheck it each time the
	-- frame takes a tier.
	hooksecurefunc(ProfessionsFrame, "SetProfessionInfo", function(frame)
		frame.CraftingPage.RecipeList.FilterDropdown:ValidateResetState()
	end)

	-- The first time the window opens in a session, its recipes tab has
	-- no saved filters yet, so SetTab applies the default ones, which
	-- select the newest learned tier and undo the request
	-- (Blizzard_ProfessionsFrame.lua:165, 495; Blizzard_Professions.lua:
	-- 1166, 1210). Select the asked-for tier again after SetTab, with the
	-- event the window's own filter menu sends (Blizzard_Professions.lua:
	-- 1300). Later opens keep the tier, so this does nothing then.
	hooksecurefunc(ProfessionsFrame, "SetTab", function()
		local pending = pendingTier
		pendingTier = nil
		if not pending then
			return
		end
		local base = C_TradeSkillUI.GetBaseProfessionInfo()
		local child = C_TradeSkillUI.GetChildProfessionInfo()
		if base and base.professionID == pending.skillLine and child and child.professionID ~= pending.tierID then
			local info = C_TradeSkillUI.GetProfessionInfoBySkillLineID(pending.tierID)
			EventRegistry:TriggerEvent("Professions.SelectSkillLine", info)
		end
	end)
end

-- Opens a profession's window on the bar's tier: the pinned tier, or
-- Auto's, the highest tier learned. The window's expansion choice, in
-- its filter menu, is the profession's child skill line, and the window
-- keeps the last one chosen, so always set it. This opens it already
-- set, the way Blizzard opens a recipe link on its tier: leave the frame
-- a request, then open the profession, and the frame applies the request
-- when the profession's data arrives (ProfessionsUtil.lua,
-- OpenProfessionFrameToRecipe). An untrained tier isn't among the
-- window's expansions, so an untrained pin opens on Auto's tier. A
-- profession without tiers opens as the game chooses.
function ns.openProfession(skillLine)
	local tiers = ns.getTiers(skillLine)
	local tier = ns.getShownTier(skillLine, tiers)
	if not (tier and tier.trained) then
		tier = ns.getAutoTier(tiers)
	end
	pendingTier = nil
	if tier and ProfessionsFrame_LoadUI() then
		hookProfessionsFrame()
		pendingTier = { skillLine = skillLine, tierID = tier.id }
		ProfessionsFrame:SetOpenRecipeResponse(tier.id)
	end
	C_TradeSkillUI.OpenTradeSkill(skillLine)
end

-- tierName is the expansion tier the bar shows, such as "Dragon Isles",
-- or nil for a profession without tiers. newTierName is the newest
-- tier's name when it isn't trained, which shows the alert, or nil.
-- pinned is true when the player pinned the tier. A pinned tier may be
-- untrained, with a maxRank of 0.
function ns.drawBar(name, iconID, rank, rankModifier, maxRank, numSpells, skillLine, tierName, newTierName, pinned, y)
	local name2, iconID2
	local barx, btnax, btnbx
	-- The gathering professions overwrite name with their journal spell's
	-- name below, so keep the profession's own name for the bars table key
	-- and the bar text. ns.cleanUp matches bars to professions by this name.
	local profName = name
	-- How full the bar is. An untrained tier reads 0/0, so draw it empty
	-- rather than divide by zero.
	local fill = 0
	if maxRank > 0 then
		fill = (rank + rankModifier) / maxRank
	end
--	print("Profession: " .. name .. ", skillLine: " .. skillLine .. ", iconID: " .. iconID)
	if shSettings.options.shRev == false then
		-- Skill Bar XbPoint
		barx = 6
		-- Skill Button 1 X Point
		btnax = 0
		-- Skill Button 2 X Point
		btnbx = 0
	else
		-- Skill Bar X Point
		barx = 42
		-- Skill Button 1 X Point
		btnax = -197
		-- Skill Button 2 X Point
		btnbx = 0
	end

	local bar = bars[name]
	if not bar then --if bar doesn't exist
		-- The Skill bar
		bar = CreateFrame("StatusBar", nil, ns.barFrame, "BackdropTemplate")
		bar:SetFrameStrata("BACKGROUND")
		bar:SetPoint("TOPLEFT", ns.barFrame, "TOPLEFT", barx, y)
		bar:SetSize(160,18)
		bar:SetBackdrop(ns.barBG)
		bar:SetBackdropColor(shSettings.colors.baser, shSettings.colors.baseg, shSettings.colors.baseb, shSettings.colors.half)
		bar:SetStatusBarTexture("Interface\\PaperDollInfoFrame\\UI-Character-Skills-Bar")
		bar:SetStatusBarColor(shSettings.colors.baser, shSettings.colors.baseg, shSettings.colors.baseb, shSettings.colors.full)
		bar:SetMinMaxValues(0,1)
		bar:SetValue(fill)
		bar:SetScript("OnEnter", function(self) barTooltip(self); ns.mouseOverEnter(); end)
		bar:SetScript("OnLeave", function(self) GameTooltip:Hide(); ns.mouseOverLeave(); end)
		bar:SetScript("OnMouseUp", function(self, button)
			if button == "RightButton" then
				GameTooltip:Hide()
				openTierMenu(self)
			end
		end)

		-- The text on the Skill Bar
		local barTxt = bar:CreateFontString(nil, "ARTWORK");
		barTxt:SetFont("Fonts\\FRIZQT__.TTF", 10);
		barTxt:SetPoint("CENTER", bar, "CENTER", 0, 1);
		bar.text = barTxt

		-- The training alert, a red "!" at the bar's left edge, shown when
		-- the newest tier isn't trained. QuestNormal is the yellow "!"
		-- over quest givers, made gray and tinted red. Scale it to 16
		-- high and keep the atlas's shape.
		local alert = bar:CreateTexture(nil, "OVERLAY")
		alert:SetAtlas("QuestNormal", true)
		local w, h = alert:GetSize()
		alert:SetSize(w * 16 / h, 16)
		alert:SetDesaturated(true)
		alert:SetVertexColor(1, 0.3, 0.3)
		alert:SetPoint("LEFT", bar, "LEFT", 2, 0)
		bar.alert = alert

		-- The pin mark at the bar's right edge, shown while the bar's tier
		-- is pinned. friends-icon-pinned is the pin Blizzard's Recent
		-- Allies list marks pinned players with. Scale it to 14 high and
		-- keep the atlas's shape.
		local pin = bar:CreateTexture(nil, "OVERLAY")
		pin:SetAtlas("friends-icon-pinned", true)
		w, h = pin:GetSize()
		pin:SetSize(w * 14 / h, 14)
		pin:SetPoint("RIGHT", bar, "RIGHT", -2, 0)
		bar.pin = pin

		-- Text formatting for the text on the Skill Bar
		bar.text:SetFormattedText("|cFFFFFF00%s: |cFFFFFFFF%s+%s/%s", name, rank, rankModifier, maxRank)

		-- The first button on the skills action bar
		local barBtn1 = CreateFrame("Button", nil, bar, "SecureActionButtonTemplate");
		barBtn1:SetSize(18,18);
		barBtn1:SetMouseClickEnabled(true);
		barBtn1:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight");
		if skillLine == 356 or skillLine == 186 or skillLine == 393 or skillLine == 182 then
			if numSpells == 2 then
				--Is Fishing or Mining or Skinning or Herbalism swap spell 1 and 2
				name2 = name
				iconID2 = iconID			
				name, iconID = ns.getButton(skillLine, numSpells)
			else
				--nothing
			end
		end
		barBtn1:SetNormalTexture(iconID)
		barBtn1:SetScript("OnEnter", function(self)	GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:ClearLines();	 GameTooltip:AddLine(name); GameTooltip:Show(); ns.mouseOverEnter(); end)
		barBtn1:SetScript("OnLeave", function(self) GameTooltip:Hide(); ns.mouseOverLeave(); end)
		-- Closes the profession window when it shows this profession, or
		-- opens it. Asks the game rather than remembering, because the
		-- window also closes with its X button or Escape. ProfessionsFrame
		-- is nil until Blizzard_Professions loads.
		barBtn1:SetScript("OnClick", function(self)
			local base = C_TradeSkillUI.GetBaseProfessionInfo()
			if ProfessionsFrame and ProfessionsFrame:IsShown() and base and base.professionID == skillLine then
				C_TradeSkillUI.CloseTradeSkill()
			else
				ns.openProfession(skillLine)
			end
		end);
		bar.btn1 = barBtn1

		-- The second button on the skills action bar if applicable
		if numSpells == 2 then
--			print("Button 2" .. name)
			-- Alchemy, Blacksmithing, Leatherworking, or Tailoring
			if skillLine == 171 or skillLine == 164 or skillLine == 165 or skillLine == 197 then
				ns.print("Found a second spell for " .. name .. ". Please report this.")
			elseif skillLine == 202 then
				--Engineering Do nothing
			else
				local barBtn2 = CreateFrame("Button", nil, barBtn1, "SecureActionButtonTemplate");
				barBtn2:SetPoint("TOPLEFT", barBtn1, "TOPRIGHT", btnbx, 0);
				barBtn2:SetSize(18,18);
				barBtn2:SetMouseClickEnabled(true);
				barBtn2:RegisterForClicks("AnyUp", "AnyDown");
				if skillLine == 356 or skillLine == 186 or skillLine == 393 or skillLine == 182 then
					--is Fishing nothing
				else
					name2, iconID2 = ns.getButton(skillLine, numSpells)
				end
--				print("name2 " ..name2.. ", iconID2 " ..iconID2)
				barBtn2:SetNormalTexture(iconID2)
				barBtn2:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight");
				barBtn2:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:ClearLines(); GameTooltip:AddLine(name2); GameTooltip:Show(); ns.mouseOverEnter(); end)
				barBtn2:SetScript("OnLeave", function(self) GameTooltip:Hide(); ns.mouseOverLeave(); end)
				barBtn2:SetAttribute("type1", "spell");
				barBtn2:SetAttribute("spell", name2);
				bar.btn2 = barBtn2
			end
		end

		-- Add to the array
		bars[profName] = bar
	else --if bar exists
		bar:ClearAllPoints()
	end

	bar:SetPoint("TOPLEFT", ns.frame, "TOPLEFT", barx, y-4)
	-- Place the first button on every draw, not only when the bar is new,
	-- so Reverse applies without a reload. The second button is anchored
	-- to the first and follows it.
	bar.btn1:ClearAllPoints()
	bar.btn1:SetPoint("TOPLEFT", bar, "TOPRIGHT", btnax, 0)
	bar:SetValue(fill)

	-- What the bar's tooltip shows, read when the mouse enters
	bar.profName = profName
	bar.skillLine = skillLine
	bar.tierName = tierName
	bar.newTierName = newTierName
	bar.pinned = pinned
	if maxRank > 0 then
		bar.levelText = format("%s+%s/%s", rank, rankModifier, maxRank)
	else
		bar.levelText = "not trained"
	end
	bar.alert:SetShown(newTierName ~= nil)
	bar.pin:SetShown(pinned == true)

	if maxRank > 0 and rank == maxRank then -- set maxed skill level bar royal blue
		bar:SetStatusBarColor(shSettings.colors.maxr, shSettings.colors.maxg, shSettings.colors.maxb, shSettings.colors.full)
		bar:SetBackdropColor(shSettings.colors.maxr, shSettings.colors.maxg, shSettings.colors.maxb, shSettings.colors.half)
		
		bar.text:SetFormattedText("|cFF00FF00%s: |cFFFFFFFF%s+%s/%s", profName, rank, rankModifier, maxRank)
	else -- otherwise keep bar green
		bar:SetStatusBarColor(shSettings.colors.baser, shSettings.colors.baseg, shSettings.colors.baseb, shSettings.colors.full)
		bar:SetBackdropColor(shSettings.colors.baser, shSettings.colors.baseg, shSettings.colors.baseb, shSettings.colors.half)
		
		bar.text:SetFormattedText("|cFFFFFF00%s: |cFFFFFFFF%s+%s/%s", profName, rank, rankModifier, maxRank)
	end

	ns.frame:SetHeight((y - 27)* -1)
	ns.barFrame:SetHeight((y - 27)* -1)
end

function ns.updateData()
	-- The bars carry secure action buttons, which can't be created, moved
	-- or shown in combat. Defer the whole update until combat ends.
	if InCombatLockdown() then
		ns.eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	
	-- Capture the SkillIndes for the players Professions
	local prof1, prof2, archaeology, fishing, cooking = GetProfessions()

	local profs = {}

	if shSettings.options.shPrim1 == true then
		-- Build an array of primary professions
		tinsert(profs, prof1)
	end	

	if shSettings.options.shPrim2 == true then
		-- Build an array of primary professions
		tinsert(profs, prof2)
	end

	if shSettings.options.shArch == true then
		-- Build an array of primary professions
		tinsert(profs, archaeology)
	end

	if shSettings.options.shFish == true then
		-- Build an array of primary professions
		tinsert(profs, fishing)
	end

	if shSettings.options.shCook == true then
		-- Build an array of primary professions
		tinsert(profs, cooking)
	end

--	table.foreach(profs, print)
	-- Each bar's vertical offset in the window, 18 lower for each bar
	local y = -19
	-- Names of the professions drawn this update, for ns.cleanUp
	local shown = {}
	for k, v in pairs(profs) do
		-- Fetch the details for each Profession
		-- name, icon, skillLevel, maxSkillLevel, numAbilities, spelloffset, skillLine, skillModifier, specializationIndex, specializationOffset
		local name, iconLink, rank, maxRank, numSpells, spelloffset, skillLine, rankModifier, specializationIndex, specializationOffset = GetProfessionInfo(v)
		-- The bar shows the pinned tier, or Auto's, the highest tier
		-- learned. A profession without tiers, such as Archaeology, keeps
		-- GetProfessionInfo's levels and has no tier name.
		local tiers = ns.getTiers(skillLine)
		local tier, pinned = ns.getShownTier(skillLine, tiers)
		local tierName
		if tier then
			rank, rankModifier, maxRank, tierName = tier.rank, tier.modifier, tier.max, tier.name
		end
		-- The alert shows only when the newest tier isn't trained.
		local newest = tiers[1]
		local newTierName
		if newest and not newest.trained then
			newTierName = newest.name
		end
--		print(name .. ", " .. iconLink .. ", " .. rank .. ", " .. maxRank .. ", " .. numSpells .. ", " .. spelloffset .. ", " .. skillLine .. ", " .. rankModifier .. ", " .. specializationIndex .. ", " .. specializationOffset)
		ns.drawBar(name, iconLink, rank, rankModifier, maxRank, numSpells, skillLine, tierName, newTierName, pinned, y)
		y = y - 18

		shown[name] = true
	end
	ns.cleanUp(shown)
end

-- Shows the bars of the professions drawn this update and hides the
-- rest, such as a bar turned off in options or a profession unlearned.
function ns.cleanUp(shown)
	for name, bar in pairs(bars) do
		bar:SetShown(shown[name] == true)
	end
end

-- Returns the name and icon of a profession's extra spell, the Spells
-- entry in ns.skillNames, or nothing when spellNum isn't 2 or the
-- profession has no extra spell.
function ns.getButton(skillLine, spellNum)
	if spellNum ~= 2 then return end
	local profession = ns.skillNames["_" .. skillLine]
	local spell = profession and profession.Spells
	if not spell then return end
	-- The parentheses keep only GetSpellTexture's first return, the icon.
	return C_Spell.GetSpellName(spell.ID), (C_Spell.GetSpellTexture(spell.ID))
end
