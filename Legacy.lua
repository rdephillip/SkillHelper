-- Title: Skill Helper
-- Author: JerichoHM, LownIgnitus
-- Desc: The Legacy layout: a skill bar per profession, with its buttons

local addonName, ns = ...

-- The bars, by profession name. Kept across updates and reused.
local bars = {}

-- Draws one profession's bar, y below the window's top. info is the
-- profession's entry from ns.updateData.
local function drawBar(info, y)
	local name, iconID, rank, rankModifier, maxRank, numSpells, skillLine =
		info.profName, info.icon, info.rank, info.modifier, info.max, info.numSpells, info.skillLine
	local name2, iconID2
	local barx, btnax, btnbx
	-- The gathering professions overwrite name with their journal spell's
	-- name below, so keep the profession's own name for the bars table key
	-- and the bar text. cleanUp matches bars to professions by this name.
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
		bar:SetScript("OnEnter", function(self) ns.professionTooltip(self, self.info); ns.mouseOverEnter(); end)
		bar:SetScript("OnLeave", function(self) GameTooltip:Hide(); ns.mouseOverLeave(); end)
		bar:SetScript("OnMouseUp", function(self, button)
			if button == "RightButton" then
				GameTooltip:Hide()
				ns.openTierMenu(self, self.info)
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
		barBtn1:SetScript("OnClick", function(self) ns.toggleProfession(skillLine) end);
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

	-- What the bar's tooltip and tier menu show, read when used
	bar.info = info
	bar.alert:SetShown(info.newTierName ~= nil)
	bar.pin:SetShown(info.pinned)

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

-- Shows the bars of the professions drawn this update and hides the
-- rest, such as a bar turned off in options or a profession unlearned.
local function cleanUp(shown)
	for name, bar in pairs(bars) do
		bar:SetShown(shown[name] == true)
	end
end

-- Draws every profession's bar, one under another, in ns.updateData's
-- order, and hides the bars of the professions not drawn.
local function draw(entries)
	-- Each bar's vertical offset in the window, 18 lower for each bar
	local y = -19
	-- Names of the professions drawn this update, for cleanUp
	local shown = {}
	for _, info in ipairs(entries) do
		drawBar(info, y)
		y = y - 18
		shown[info.profName] = true
	end
	cleanUp(shown)
end

-- The window's size in Legacy before the first bar sets its height.
local WIDTH, HEIGHT = 208, 36

-- Switching to Legacy: the window's backdrop, title bar and bars show.
local function show()
	ns.frame:SetBackdrop(ns.frameBG)
	ns.frame:SetSize(WIDTH, HEIGHT)
	ns.titleBar:Show()
	ns.barFrame:Show()
end

-- The whole window fades, down to the Minimum alpha setting.
local function setFade(amount)
	ns.frame:SetAlpha(1 - (1 - shSettings.options.shalpha) * amount)
end

-- Switching away: the window goes back to full alpha, since other
-- layouts fade their own parts and not the window.
local function hide()
	ns.frame:SetAlpha(1)
	ns.frame:SetBackdrop(nil)
	ns.titleBar:Hide()
	ns.barFrame:Hide()
end

ns.layouts.legacy = { show = show, hide = hide, draw = draw, setFade = setFade }
