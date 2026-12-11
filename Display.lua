-- Title: Skill Helper
-- Author: JerichoHM, LownIgnitus
-- Desc: The main window, its layout and mouseover, and hiding it in pet battles

local addonName, ns = ...

-- Places the window at its saved position.
function ns.applyPosition()
	local pos = shSettings.position
	ns.frame:ClearAllPoints()
	ns.frame:SetPoint(pos.point, UIParent, pos.relativePoint, pos.x, pos.y)
end

-- Saves where the window is now. After a drag the frame has one point,
-- relative to UIParent.
function ns.savePosition()
	local point, _, relativePoint, x, y = ns.frame:GetPoint()
	local pos = shSettings.position
	pos.point, pos.relativePoint, pos.x, pos.y = point, relativePoint, x, y
end

-- The title bar buttons share one size, which fits above the first bar.
local titleButtonSize = 16
-- Where the button starts in the old micro button art, from its top.
local microTop = 24 / 64

function ns.mainFrame()
	-- ns.frame Core UI
	-- The position is kept in shSettings.position, so the client's own
	-- layout cache must not move the window too.
	ns.frame = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
	ns.frame:SetDontSavePosition(true)
	ns.applyPosition()
	ns.frame:SetFrameStrata("BACKGROUND")
	ns.frame:SetBackdrop(ns.frameBG)
	ns.frame:SetSize(208, 36)

	--Mouse Enabling, Movement constraints, and Movment functions
	-- The window moves only in Edit Mode (see ns.editModeInit). The mouse
	-- stays enabled for the mouseover fade.
	ns.frame:SetMovable(true)
	ns.frame:SetClampedToScreen(true)
	ns.frame:EnableMouse(true)

	-- Mouse Over Functionality
	ns.frame:SetScript("OnEnter", function(self) ns.mouseOverEnter(); end)
	ns.frame:SetScript("OnLeave", function(self) ns.mouseOverLeave(); end)

	-- Title bar, Legacy only. Its parts sit on one frame, so the layout
	-- can hide them together.
	ns.titleBar = CreateFrame("Frame", nil, ns.frame)
	ns.titleBar:SetAllPoints()
	do
		-- Title
		ns.frame.title = ns.titleBar:CreateFontString(nil, "BACKGROUND")
		ns.frame.title:SetFont("Fonts\\FRIZQT__.TTF", 12)
		ns.frame.title:SetSize(125, 16)
		ns.frame.title:SetPoint("TOPLEFT", ns.frame, "TOPLEFT", 10, -3)		
		ns.frame.title:SetText(C_AddOns.GetAddOnMetadata(addonName, "Title") .. " " .. C_AddOns.GetAddOnMetadata(addonName, "Version"))
		ns.frame.title:SetScript("OnEnter", function(self) ns.mouseOverEnter(); end)
		ns.frame.title:SetScript("OnLeave", function(self) ns.mouseOverLeave(); end)

		-- Buttons (Options|Profs). The addon list entry and /shelper toggle
		-- show and hide the window.
		-- Prof Open Button
		local shFrameProfsButton = CreateFrame("Button", nil, ns.titleBar)
		shFrameProfsButton:SetFrameStrata("LOW")
		shFrameProfsButton:SetSize(titleButtonSize, titleButtonSize)
		shFrameProfsButton:SetPoint("TOPRIGHT", ns.frame, "TOPRIGHT", -4, -2)

		shFrameProfsButton:SetScript("OnClick", function(self) ToggleProfessionsBook(); end)
		shFrameProfsButton:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT");
												GameTooltip:ClearLines();
												GameTooltip:AddLine("Professions Pane");
												GameTooltip:AddLine("Click to Open the Professions Pane.");
												GameTooltip:Show();
												ns.mouseOverEnter(); end)
		shFrameProfsButton:SetScript("OnLeave", function(self) GameTooltip:Hide();
												ns.mouseOverLeave(); end)

		shFrameProfsButton:SetNormalTexture("Interface\\Buttons\\UI-MicroButton-Spellbook-Up")
		shFrameProfsButton:SetPushedTexture("Interface\\Buttons\\UI-MicroButton-Spellbook-Down")
		shFrameProfsButton:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")
		-- The old micro button art is a 32 by 64 texture with empty space
		-- above the button, so show only the button, as the options icon
		-- fills its square.
		shFrameProfsButton:GetNormalTexture():SetTexCoord(0, 1, microTop, 1)
		shFrameProfsButton:GetPushedTexture():SetTexCoord(0, 1, microTop, 1)

		-- Options Open Button
		local shFrameOptionsButton = CreateFrame("Button", nil, ns.titleBar)
		shFrameOptionsButton:SetFrameStrata("LOW")
		shFrameOptionsButton:SetSize(titleButtonSize, titleButtonSize)
		shFrameOptionsButton:SetPoint("RIGHT", shFrameProfsButton, "LEFT", -2, 0)

		shFrameOptionsButton:SetScript("OnClick", function(self) ns.option(); end)
		shFrameOptionsButton:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT");
													GameTooltip:ClearLines();
													GameTooltip:AddLine("Skill Helper Options");
													GameTooltip:AddLine("Click to Open Skill Helper Options Pane.");
													GameTooltip:Show();
													ns.mouseOverEnter(); end)
		shFrameOptionsButton:SetScript("OnLeave", function(self) GameTooltip:Hide();
													ns.mouseOverLeave(); end)

		shFrameOptionsButton:SetNormalTexture("Interface\\ICONS\\INV_Eng_GearspringParts")
		shFrameOptionsButton:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight")
	end

	-- ns.barFrame
	ns.barFrame = CreateFrame("Frame", nil, ns.frame)
	ns.barFrame:SetSize(200, 26)
	ns.barFrame:SetPoint("TOPLEFT", ns.frame, "TOPLEFT", 20, -3)

	ns.editModeInit()

	-- Display Main frame
	ns.frame:Show()
end
-- Shows or hides the window as shSettings.options.shHidden says.
function ns.applyShown()
	ns.frame:SetShown(not shSettings.options.shHidden)
end

function ns.applyScale()
	ns.frame:SetScale(shSettings.options.shscale)
end

-- How long the mouseover fade takes, in seconds: quick to show, slower
-- to fade away.
local FADE_IN, FADE_OUT = 0.15, 0.4

-- How far the window has faded, from 0 (shown) to 1 (faded). Each
-- layout turns it into alphas for its own parts, with setFade.
local fadeAmount = 0

-- Fades the layout drawn to the current amount. Before the first draw
-- there is none; the first draw calls this again.
function ns.applyFade()
	if ns.activeLayout then
		ns.activeLayout.setFade(fadeAmount)
	end
end

local function setFade(amount)
	fadeAmount = amount
	ns.applyFade()
end

-- Eases the fade amount to a target over a duration, one step each
-- frame. Its own frame, not Blizzard's UIFrameFade, which also shows the
-- frame it fades (FrameUtil.lua:337), and the window can't be shown in
-- combat; alpha can change at any time.
local fader = CreateFrame("Frame")
fader:Hide()
fader:SetScript("OnUpdate", function(self, elapsed)
	self.time = self.time + elapsed
	local t = math.min(self.time / self.duration, 1)
	setFade(self.from + (self.to - self.from) * t)
	if t >= 1 then
		self:Hide()
	end
end)

local function fadeTo(amount, duration)
	fader.from, fader.to = fadeAmount, amount
	fader.time, fader.duration = 0, duration
	fader:Show()
end

-- Fades the window while mouseover is on, or shows it fully. The mouse
-- is away whenever this runs from the options page. A change of setting
-- applies at once and stops any fade.
function ns.applyAlpha()
	fader:Hide()
	setFade(shSettings.options.shMouseOver and 1 or 0)
end

function ns.initialize()
	ns.applyScale()
	ns.applyShown()
	ns.applyAlpha()
	ns.updateData()
end

function ns.mouseOverEnter()
	if shSettings.options.shMouseOver == true then
		fadeTo(0, FADE_IN)
	end
end

-- Moving from the window onto one of its buttons or rings leaves one
-- frame for another, so fade only once the mouse is off the whole window.
function ns.mouseOverLeave()
	if shSettings.options.shMouseOver == true and not ns.frame:IsMouseOver() then
		fadeTo(1, FADE_OUT)
	end
end

-- Edit Mode
-- While the player has Blizzard's Edit Mode open, the window gets the
-- same highlight as Blizzard's frames and can be dragged; it can't be
-- moved anywhere else. It is our own overlay, not Blizzard's selection template: that
-- template's OnMouseDown selects its parent in EditModeManagerFrame,
-- which would put our frame into Edit Mode's own state.

-- Blizzard's selection border, copied from EditModeSystemSelectionLayout,
-- which is local to EditModeSystemTemplates.lua.
local editModeLayout = {
	["TopRightCorner"] = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, x = 8, y = 8 },
	["TopLeftCorner"] = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, x = -8, y = 8 },
	["BottomLeftCorner"] = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, x = -8, y = -8 },
	["BottomRightCorner"] = { atlas = "%s-NineSlice-Corner", mirrorLayout = true, x = 8, y = -8 },
	["TopEdge"] = { atlas = "_%s-NineSlice-EdgeTop" },
	["BottomEdge"] = { atlas = "_%s-NineSlice-EdgeBottom" },
	["LeftEdge"] = { atlas = "!%s-NineSlice-EdgeLeft" },
	["RightEdge"] = { atlas = "!%s-NineSlice-EdgeRight" },
	["Center"] = { atlas = "%s-NineSlice-Center", x = -8, y = 8, x1 = 8, y1 = -8 },
}

function ns.editModeInit()
	local overlay = CreateFrame("Frame", nil, ns.frame, "NineSliceCodeTemplate")
	overlay:SetAllPoints(ns.frame)
	overlay:SetFrameStrata("MEDIUM")
	overlay:SetFrameLevel(1000)
	-- Stay fully visible when mouseover fades the window.
	overlay:SetIgnoreParentAlpha(true)
	NineSliceUtil.ApplyLayout(overlay, editModeLayout, "editmode-actionbar-highlight")
	overlay:Hide()

	local label = overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("CENTER")
	label:SetText(C_AddOns.GetAddOnMetadata(addonName, "Title"))

	overlay:EnableMouse(true)
	overlay:RegisterForDrag("LeftButton")
	-- The window holds secure buttons, so it can't move in combat.
	overlay:SetScript("OnDragStart", function()
		if not InCombatLockdown() then
			ns.frame:StartMoving()
		end
	end)
	overlay:SetScript("OnDragStop", function()
		ns.frame:StopMovingOrSizing()
		ns.savePosition()
	end)

	EventRegistry:RegisterCallback("EditMode.Enter", function()
		-- A hidden window shows so it can be placed.
		if not InCombatLockdown() then
			ns.frame:Show()
		end
		overlay:Show()
	end, ns)
	EventRegistry:RegisterCallback("EditMode.Exit", function()
		overlay:Hide()
		-- Hide a hidden window again. In combat it can't be hidden, so it
		-- stays shown until the player toggles it.
		if shSettings.options.shHidden and not InCombatLockdown() then
			ns.frame:Hide()
		end
	end, ns)
end

-- ns.frame Hide on Pet Battle
PetBattleFrame:HookScript("OnShow",function() ns.frame:Hide(); end);
PetBattleFrame:HookScript("OnHide",function() if shSettings.options.shHidden == false then ns.frame:Show(); end end);
