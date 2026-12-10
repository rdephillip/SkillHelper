-- Title: Skill Helper
-- Author: JerichoHM, LownIgnitus
-- Desc: The options panel, and the Addon Compartment entry that opens it

local addonName, ns = ...

-- Skill Helper Options
-- The category Settings.RegisterCanvasLayoutCategory returns. Kept so
-- ns.option can open the panel by ID, which Settings.OpenToCategory needs.

function ns.optionsInit()
	local shOptions = CreateFrame("Frame", nil, SettingsPanel.Container);
	local panelWidth = SettingsPanel.Container:GetWidth() -- ~623
	local wideWidth = panelWidth - 40
	shOptions:SetWidth(wideWidth)
	shOptions:Hide();
	shOptions.name = "Skill Helper"
	local shOptionsBG = { edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", tile = true, edgeSize = 16 }

	-- Special thanks to Ro for inspiration for the overall structure of this options panel (and the title/version/description code)
	local function createfont(fontName, r, g, b, anchorPoint, relativeto, relativePoint, cx, cy, xoff, yoff, text)
		local font = shOptions:CreateFontString(nil, "BACKGROUND", fontName)
		font:SetJustifyH("LEFT")
		font:SetJustifyV("TOP")
		if type(r) == "string" then -- r is text, not position
			text = r
		else
			if r then
				font:SetTextColor(r, g, b, 1)
			end
			font:SetSize(cx, cy)
			font:SetPoint(anchorPoint, relativeto, relativePoint, xoff, yoff)
		end
		font:SetText(text)
		return font
	end

	-- Special thanks to Hugh & Simca for checkbox creation 
	-- key stores the checkbox in ns.optionChecks, so the toggles in
	-- other files can update it without a global frame name.
	ns.optionChecks = {}
	local function createcheckbox(text, cx, cy, anchorPoint, relativeto, relativePoint, xoff, yoff, key, font)
		local checkbox = CreateFrame("CheckButton", nil, shOptions, "UICheckButtonTemplate")
		ns.optionChecks[key] = checkbox
		checkbox:SetPoint(anchorPoint, relativeto, relativePoint, xoff, yoff)
		checkbox:SetSize(cx, cy)
		local checkfont = font or "GameFontNormal"
		checkbox.text:SetFontObject(checkfont)
		checkbox.text:SetText(" " .. text)
		return checkbox
	end
	
	--GameFontNormalHuge GameFontNormalLarge 
	local title = createfont("SystemFont_OutlineThick_WTF", C_AddOns.GetAddOnMetadata(addonName, "Title"))
	title:SetPoint("TOPLEFT", 16, -16)
	local ver = createfont("SystemFont_Huge1", C_AddOns.GetAddOnMetadata(addonName, "Version"))
	ver:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 4, 0)
	local date = createfont("GameFontNormalLarge", "Version Date: " .. C_AddOns.GetAddOnMetadata(addonName, "X-Date"))
	date:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
	local author = createfont("GameFontNormal", "Author: " .. C_AddOns.GetAddOnMetadata(addonName, "Author"))
	author:SetPoint("TOPLEFT", date, "BOTTOMLEFT", 0, -8)
	local website = createfont("GameFontNormal", "Website: " .. C_AddOns.GetAddOnMetadata(addonName, "X-Website"))
	website:SetPoint("TOPLEFT", author, "BOTTOMLEFT", 0, -8)
	local desc = createfont("GameFontHighlight", C_AddOns.GetAddOnMetadata(addonName, "Notes"))
	desc:SetPoint("TOPLEFT", website, "BOTTOMLEFT", 0, -8)

	-- Misc Options Frame
	local shMiscFrame = CreateFrame("Frame", nil, shOptions, "BackdropTemplate")
	shMiscFrame:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -8)
	shMiscFrame:SetBackdrop(shOptionsBG)
	shMiscFrame:SetSize(240, 240)

	local miscTitle = createfont("GameFontNormal", nil, nil, nil, "TOP", shMiscFrame, "TOP", 150, 16, 0, -8, "Miscellaneous Options")

	-- Enable Mouseover
	local shMouseOverOpt = createcheckbox("Enable Mouseover of Skill Helper.", 18, 18, "TOPLEFT", miscTitle, "TOPLEFT", -40, -16, "shMouseOverOpt")

	shMouseOverOpt:SetScript("OnClick", function(self)
		if shMouseOverOpt:GetChecked() == true then
			shSettings.options.shMouseOver = true
			ns.frame:SetAlpha(shSettings.options.shalpha)
			ns.print("Mouseover |cff00ff00enabled|r!")
			--ns.frame:SetAlpha(0)
		else
			shSettings.options.shMouseOver = false
			ns.frame:SetAlpha(1)
			ns.print("Mouseover |cffff0000disabled|r!")
		end
	end)

	-- Toggle First Profession bar
	local shPrim1Opt = createcheckbox("Hide First Primary Profession bar.", 18, 18, "TOPLEFT", shMouseOverOpt, "BOTTOMLEFT", 0, 0, "shPrim1Opt")

	shPrim1Opt:SetScript("OnClick", function(self) ns.toggleBar("shPrim1", "First Primary") end)

	-- Toggle Second Profession bar
	local shPrim2Opt = createcheckbox("Hide Second Primary Profession bar.", 18, 18, "TOPLEFT", shPrim1Opt, "BOTTOMLEFT", 0, 0, "shPrim2Opt")

	shPrim2Opt:SetScript("OnClick", function(self) ns.toggleBar("shPrim2", "Second Primary") end)

	-- Toggle Archaeology Profession bar
	local shArchOpt = createcheckbox("Hide Archaeology Profession bar.", 18, 18, "TOPLEFT", shPrim2Opt, "BOTTOMLEFT", 0, 0, "shArchOpt")

	shArchOpt:SetScript("OnClick", function(self) ns.toggleBar("shArch", "Archaeology") end)

	-- Toggle Fishing Profession bar
	local shFishOpt = createcheckbox("Hide Fishing Profession bar.", 18, 18, "TOPLEFT", shArchOpt, "BOTTOMLEFT", 0, 0, "shFishOpt")

	shFishOpt:SetScript("OnClick", function(self) ns.toggleBar("shFish", "Fishing") end)

	-- Toggle Cooking Profession bar
	local shCookOpt = createcheckbox("Hide Cooking Profession bar.", 18, 18, "TOPLEFT", shFishOpt, "BOTTOMLEFT", 0, 0, "shCookOpt")

	shCookOpt:SetScript("OnClick", function(self) ns.toggleBar("shCook", "Cooking") end)

	-- Old addon style
	local shLayoutOpt = createcheckbox("Use new GUI Layout for Skill Helper.", 18, 18, "TOPLEFT", shCookOpt, "BOTTOMLEFT", 0, 0, "shLayoutOpt")
	shLayoutOpt:SetScript("OnClick", function() ns.layoutToggle() end)

	-- Layout addition Description
	local layDesc = createfont("GameFontNormal", "Requires a /reload.")
	layDesc:SetPoint("TOPLEFT", shLayoutOpt, "BOTTOMLEFT", 35, 0)

	-- Reverse the skill bars, buttons, and link frame
	local shRevOpt = createcheckbox("Reverse the Skill Helper frame.", 18, 18, "TOPLEFT", layDesc, "BOTTOMLEFT", -35, 0, "shRevOpt")
	--shRevOpt:Disable()

	shRevOpt:SetScript("OnClick", function() ns.revToggle() end)

	-- Reload button for the layout setting, which needs a reload
	local reloadBtn = CreateFrame("Button", nil, shMiscFrame, "UIPanelButtonTemplate")
	reloadBtn:SetSize(54, 18)
	reloadBtn:SetPoint("TOPLEFT", layDesc, "TOPRIGHT", 10, 4)

	reloadBtn:SetScript("OnClick", function(self)	ReloadUI(); end);

	-- Button text
	local reloadTxt = reloadBtn:CreateFontString(nil, "ARTWORK");
	reloadTxt:SetFontObject("GameFontNormal");
	reloadTxt:SetPoint("CENTER", reloadBtn, "CENTER", 0, 0);
	reloadBtn.text = reloadTxt
	reloadBtn.text:SetText("Reload")

	-- Scale Frame
	local shScaleFrame = CreateFrame("Frame", nil, shOptions, "BackdropTemplate")
	shScaleFrame:SetPoint("TOPLEFT", shMiscFrame, "TOPRIGHT", 8, 0)
	shScaleFrame:SetBackdrop(shOptionsBG)
	shScaleFrame:SetSize(150, 75)

	-- Skill Helper Scale
	local shScale = CreateFrame("Slider", nil, shScaleFrame, "OptionsSliderTemplate")
	shScale:SetSize(120, 16)
	shScale:SetOrientation('HORIZONTAL')
	shScale:SetPoint("TOP", shScaleFrame, "TOP", 0, -25)

	shScale.Low:SetText('0.5') -- Sets left side of slider text [default is "Low"]
	shScale.High:SetText('1.5') -- Sets right side of slider text [default is "High"]
	shScale.Text:SetText('|cffFFCC00Scale|r') -- Sets the title text [top-center of slider]

	shScale:SetMinMaxValues(0.5, 1.5)
	shScale:SetValueStep(0.05);

	-- Scale Display Editbox
	local shScaleDisplay = CreateFrame("Editbox", nil, shScaleFrame, "InputBoxTemplate")
	shScaleDisplay:SetSize(32, 16)
	shScaleDisplay:ClearAllPoints()
	shScaleDisplay:SetPoint("TOP", shScale, "BOTTOM", 0, -10)
	shScaleDisplay:SetAutoFocus(false)
	shScaleDisplay:SetEnabled(false)
	shScaleDisplay:SetText(shSettings.options.shscale)

	shScale:SetScript("OnValueChanged", function(self, value)
		value = Round(value * 20) / 20
		ns.frame:SetScale(value)
		shSettings.options.shscale = value
		shScaleDisplay:SetText(shSettings.options.shscale)
	--	print(shSettings.options.shscale)
	end);

	-- Alpha Frame
	local shAlphaFrame = CreateFrame("Frame", nil, shOptions, "BackdropTemplate")
	shAlphaFrame:SetPoint("TOPLEFT", shScaleFrame, "TOPRIGHT", 8, 0)
	shAlphaFrame:SetBackdrop(shOptionsBG)
	shAlphaFrame:SetSize(150, 75)

	-- Skill Helper Alpha
	local shAlpha = CreateFrame("Slider", nil, shAlphaFrame, "OptionsSliderTemplate")
	shAlpha:SetSize(120, 16)
	shAlpha:SetOrientation('HORIZONTAL')
	shAlpha:SetPoint("TOP", shAlphaFrame, "TOP", 0, -25)

	shAlpha.Low:SetText('0') -- Sets left side of slider text [default is "Low"]
	shAlpha.High:SetText('1') -- Sets right side of slider text [default is "High"]
	shAlpha.Text:SetText('|cffFFCC00Minimum Alpha|r') -- Sets the title text [top-center of slider]

	shAlpha:SetMinMaxValues(0, 1)
	shAlpha:SetValueStep(0.05);

	-- Alpha Display Editbox
	local shAlphaDisplay = CreateFrame("Editbox", nil, shAlphaFrame, "InputBoxTemplate")
	shAlphaDisplay:SetSize(32, 16)
	shAlphaDisplay:ClearAllPoints()
	shAlphaDisplay:SetPoint("TOP", shAlpha, "BOTTOM", 0, -10)
	shAlphaDisplay:SetAutoFocus(false)
	shAlphaDisplay:SetEnabled(false)
	shAlphaDisplay:SetText(shSettings.options.shalpha)

	shAlpha:SetScript("OnValueChanged", function(self, value)
		value = Round(value * 20) / 20
		shSettings.options.shalpha = value
		if shSettings.options.shMouseOver == true then
			ns.frame:SetAlpha(shSettings.options.shalpha)
		end
		shAlphaDisplay:SetText(shSettings.options.shalpha)
	--	print(shSettings.options.shalpha)
	end);

	-- The Settings panel calls these on a canvas frame by name:
	-- OnRefresh each time the panel is shown, OnDefault when defaults are
	-- applied. The panel shows and hides the frame itself.
	function shOptions:OnRefresh()
		shScale:SetValue(shSettings.options.shscale);
		shAlpha:SetValue(shSettings.options.shalpha);
	end

	function shOptions:OnDefault()
		ns.reset();
	end

	-- add the Options panel to the Blizzard list
	ns.optionsCategory = Settings.RegisterCanvasLayoutCategory(shOptions, shOptions.name)
	Settings.RegisterAddOnCategory(ns.optionsCategory)
	-- End Skill Helper Options
end

function ns.option()
	Settings.OpenToCategory(ns.optionsCategory:GetID())
end

-- Addon Compartment, the addon list button by the minimap. The TOC names
-- these three globals, and Blizzard calls each with the addon name first.
function SkillHelper_OnAddonCompartmentClick(addonName, buttonName)
	if buttonName == "RightButton" then
		ns.option()
	else
		ns.toggle()
	end
end

function SkillHelper_OnAddonCompartmentEnter(addonName, menuButton)
	GameTooltip:SetOwner(menuButton, "ANCHOR_LEFT")
	GameTooltip:SetText(C_AddOns.GetAddOnMetadata(addonName, "Title"))
	GameTooltip:AddLine("Left-Click to toggle the window", 1, 1, 1)
	GameTooltip:AddLine("Right-Click to open options", 1, 1, 1)
	GameTooltip:Show()
end

function SkillHelper_OnAddonCompartmentLeave(addonName, menuButton)
	GameTooltip:Hide()
end
