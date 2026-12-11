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
	ns.frame:SetMovable(true)
	ns.frame:SetClampedToScreen(true)
	ns.frame:EnableMouse(true)
	ns.frame:RegisterForDrag("LeftButton")
	ns.frame:SetScript("OnDragStart", ns.frame.StartMoving)
	ns.frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		ns.savePosition()
	end)

	-- Mouse Over Functionality
	ns.frame:SetScript("OnEnter", function(self) ns.mouseOverEnter(); end)
	ns.frame:SetScript("OnLeave", function(self) ns.mouseOverLeave(); end)

	-- Title bar
	do
		-- Title
		ns.frame.title = ns.frame:CreateFontString(nil, "BACKGROUND")
		ns.frame.title:SetFont("Fonts\\FRIZQT__.TTF", 12)
		ns.frame.title:SetSize(125, 16)
		ns.frame.title:SetPoint("TOPLEFT", ns.frame, "TOPLEFT", 10, -3)		
		ns.frame.title:SetText(C_AddOns.GetAddOnMetadata(addonName, "Title") .. " " .. C_AddOns.GetAddOnMetadata(addonName, "Version"))
		ns.frame.title:SetScript("OnEnter", function(self) ns.mouseOverEnter(); end)
		ns.frame.title:SetScript("OnLeave", function(self) ns.mouseOverLeave(); end)

		-- Buttons (Options|Profs|Links|Lock|Close)
		-- Close Button
		local shFrameCloseButton = CreateFrame("Button", nil, ns.frame, "UIPanelCloseButton")
		shFrameCloseButton:SetFrameStrata("LOW")
		shFrameCloseButton:SetSize(18, 18)
		shFrameCloseButton:SetPoint("TOPRIGHT", ns.frame, "TOPRIGHT", -2, -2)

		shFrameCloseButton:SetScript("OnClick", function(self) ns.toggle(); end)
		shFrameCloseButton:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT"); 
												GameTooltip:ClearLines(); 
												GameTooltip:AddLine("Close");
												GameTooltip:AddLine("Click to Hide Skill Helper.");
												GameTooltip:Show();
												ns.mouseOverEnter(); end)
		shFrameCloseButton:SetScript("OnLeave", function(self) GameTooltip:Hide();
												ns.mouseOverLeave(); end)

		-- Lock Button
		local shFrameLockButton = CreateFrame("CheckButton", nil, ns.frame)
		ns.lockButton = shFrameLockButton
		shFrameLockButton:SetFrameStrata("LOW")
		shFrameLockButton:SetSize(18, 18)
		shFrameLockButton:SetPoint("TOPRIGHT", ns.frame, "TOPRIGHT", -14, -3)

		shFrameLockButton:SetScript("OnClick", function(self) ns.locker(); end)
		shFrameLockButton:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOPRIGHT");
												GameTooltip:ClearLines();
												GameTooltip:AddLine("Lock");
												GameTooltip:AddLine("Click to lock Skill Helper.");
												GameTooltip:Show();
												ns.mouseOverEnter(); end)
		shFrameLockButton:SetScript("OnLeave", function(self) GameTooltip:Hide();
												ns.mouseOverLeave(); end)

		shFrameLockButton:SetNormalTexture("Interface\\Buttons\\LockButton-Locked-Up")
		shFrameLockButton:SetPushedTexture("Interface\\Buttons\\LockButton-Unlocked-Down")
		shFrameLockButton:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
		shFrameLockButton:SetCheckedTexture("Interface\\Buttons\\LockButton-Unlocked-Up")

		-- Prof Open Button
		local shFrameProfsButton = CreateFrame("Button", nil, ns.frame)
		shFrameProfsButton:SetFrameStrata("LOW")
		shFrameProfsButton:SetSize(18, 19)
		shFrameProfsButton:SetPoint("TOPRIGHT", ns.frame, "TOPRIGHT", -26, 1) -- -42, 1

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

		-- Options Open Button
		local shFrameOptionsButton = CreateFrame("Button", nil, ns.frame)
		shFrameOptionsButton:SetFrameStrata("LOW")
		shFrameOptionsButton:SetSize(12, 12)
		shFrameOptionsButton:SetPoint("TOPRIGHT", ns.frame, "TOPRIGHT", -42, -6) -- -59, -6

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
function ns.initialize()
	ns.frame:SetScale(shSettings.options.shscale)

	if shSettings.options.shLock == true then
		ns.frame:EnableMouse(true)
		ns.lockButton:SetChecked(true)
	else
		ns.frame:EnableMouse(false)
		ns.lockButton:SetChecked(false)
	end
			
	if shSettings.options.shHidden == false then
		ns.frame:Show()
	else
		ns.frame:Hide()
	end			
	
	if shSettings.options.shMouseOver == true then
		ns.optionChecks.shMouseOverOpt:SetChecked(true)
		ns.frame:SetAlpha(shSettings.options.shalpha)
	else
		ns.optionChecks.shMouseOverOpt:SetChecked(false)
	end

	if shSettings.options.shPrim1 == true then
		ns.optionChecks.shPrim1Opt:SetChecked(false)
	else
		ns.optionChecks.shPrim1Opt:SetChecked(true)
	end

	if shSettings.options.shPrim2 == true then
		ns.optionChecks.shPrim2Opt:SetChecked(false)
	else
		ns.optionChecks.shPrim2Opt:SetChecked(true)
	end

	if shSettings.options.shArch == true then
		ns.optionChecks.shArchOpt:SetChecked(false)
	else
		ns.optionChecks.shArchOpt:SetChecked(true)
	end

	if shSettings.options.shFish == true then
		ns.optionChecks.shFishOpt:SetChecked(false)
	else
		ns.optionChecks.shFishOpt:SetChecked(true)
	end

	if shSettings.options.shCook == true then
		ns.optionChecks.shCookOpt:SetChecked(false)
	else
		ns.optionChecks.shCookOpt:SetChecked(true)
	end

	if shSettings.options.shRev == false then
		ns.optionChecks.shRevOpt:SetChecked(false)
	else
		ns.optionChecks.shRevOpt:SetChecked(true)
	end

	ns.updateData()
end

function ns.mouseOverEnter()
	if shSettings.options.shMouseOver == true then
		ns.frame:SetAlpha(1);
	end
end

function ns.mouseOverLeave()
	if shSettings.options.shMouseOver == true then
		ns.frame:SetAlpha(shSettings.options.shalpha);
	end
end

-- Edit Mode
-- While the player has Blizzard's Edit Mode open, the window gets the
-- same highlight as Blizzard's frames and can be dragged, locked or
-- not. It is our own overlay, not Blizzard's selection template: that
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
