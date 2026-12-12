-- Title: Skill Helper
-- Author: JerichoHM, LownIgnitus
-- Desc: Reads the professions shown in the window and hands them to the
-- layout, with the tooltip, tier menu and profession opening every layout
-- shares

local addonName, ns = ...

-- The layouts, by the layout setting's value. Each file that draws a
-- layout adds a table with show(), which shows the layout's parts of the
-- window, hide(), which hides them, draw(entries), which draws the
-- professions ns.updateData read, in order, and setFade(amount), which
-- fades its parts by the mouseover fade's amount, from 0 (shown) to 1
-- (faded).
ns.layouts = {}
-- The layout last drawn, so a change of layout hides the others first,
-- and the fade knows which layout to fade. nil until the first draw.
ns.activeLayout = nil

-- Shows a profession's tooltip on owner: the profession, the tier shown
-- with its level, and a red line when the newest tier isn't trained.
-- info is the profession's entry from ns.updateData.
function ns.professionTooltip(owner, info)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip:ClearLines()
	GameTooltip:AddLine(info.profName)
	if info.tierName then
		GameTooltip:AddLine(info.tierName .. ": " .. info.levelText, 1, 1, 1)
	else
		GameTooltip:AddLine(info.levelText, 1, 1, 1)
	end
	if info.tierName then
		GameTooltip:AddLine(info.pinned and "Pinned" or "Auto: the highest tier learned", 0.7, 0.7, 0.7)
	end
	if info.newTierName then
		GameTooltip:AddLine(info.newTierName .. " is not trained", 1, 0.3, 0.3)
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

-- Opens a profession's tier menu on owner: Auto first, then every tier
-- newest first with its level, untrained tiers marked with the red "!".
-- Picking an entry pins that tier, or unpins for Auto, and redraws. In
-- combat the pin saves and the redraw waits for combat to end, as
-- ns.updateData does. A profession without tiers, such as Archaeology,
-- has no menu. info is the profession's entry from ns.updateData.
function ns.openTierMenu(owner, info)
	local skillLine = info.skillLine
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

	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(info.profName)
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
-- Closes the profession window when it shows this profession, or opens
-- it on the bar's tier. Asks the game rather than remembering, because
-- the window also closes with its X button or Escape. ProfessionsFrame
-- is nil until Blizzard_Professions loads.
function ns.toggleProfession(skillLine)
	local base = C_TradeSkillUI.GetBaseProfessionInfo()
	if ProfessionsFrame and ProfessionsFrame:IsShown() and base and base.professionID == skillLine then
		C_TradeSkillUI.CloseTradeSkill()
	else
		ns.openProfession(skillLine)
	end
end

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

	-- One entry per profession, in the window's order, for the layout
	local entries = {}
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
		-- The profession's extra spell, cast by a small icon in the Modern
		-- layout: the spell Legacy's second button casts, by the same
		-- rules. Herbalism, Mining, Skinning and Fishing cast the
		-- profession's own spell, by its name, with its icon; the others
		-- cast their Spells entry in Data.lua (ns.getButton). Engineering
		-- and the crafting professions without an extra spell have none.
		-- The ring shows the profession's icon, except for those four,
		-- whose ring opens their journal and so shows the journal's icon
		-- (their Spells entry), as Legacy's first button.
		local spellName, spellIcon
		local ringIcon = iconLink
		if numSpells == 2 then
			if skillLine == 356 or skillLine == 186 or skillLine == 393 or skillLine == 182 then
				spellName, spellIcon = name, iconLink
				local _, journalIcon = ns.getButton(skillLine, numSpells)
				ringIcon = journalIcon or iconLink
			elseif skillLine ~= 202 and skillLine ~= 171 and skillLine ~= 164 and skillLine ~= 165 and skillLine ~= 197 then
				spellName, spellIcon = ns.getButton(skillLine, numSpells)
			end
		end
		local levelText = "not trained"
		if maxRank > 0 then
			levelText = format("%s+%s/%s", rank, rankModifier, maxRank)
		end
		-- tierName is the expansion tier shown, such as "Dragon Isles", or
		-- nil for a profession without tiers. newTierName is the newest
		-- tier's name when it isn't trained, which shows the alert, or
		-- nil. pinned is true when the player pinned the tier. A pinned
		-- tier may be untrained, with a max of 0. ringIcon is the Modern
		-- ring's icon. spellName and spellIcon are the extra spell's, or
		-- nil without one.
		tinsert(entries, {
			profName = name,
			icon = iconLink,
			rank = rank,
			modifier = rankModifier,
			max = maxRank,
			levelText = levelText,
			numSpells = numSpells,
			skillLine = skillLine,
			tierName = tierName,
			newTierName = newTierName,
			pinned = pinned == true,
			ringIcon = ringIcon,
			spellName = spellName,
			spellIcon = spellIcon,
		})
	end
	local layout = ns.layouts[shSettings.options.layout] or ns.layouts.legacy
	-- On a change of layout, hide the others first. The first draw hides
	-- every other layout, since the window is built with Legacy's
	-- backdrop and title bar.
	if layout ~= ns.activeLayout then
		for _, other in pairs(ns.layouts) do
			if other ~= layout then
				other.hide()
			end
		end
		layout.show()
		ns.activeLayout = layout
	end
	layout.draw(entries)
	-- Draw the new layout at the current fade, new rings included.
	ns.applyFade()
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
