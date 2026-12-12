-- Title: Skill Helper
-- Author: JerichoHM, LownIgnitus
-- Desc: The Modern layout: a row of round profession icons, each in a ring that fills with its skill

local addonName, ns = ...

-- Ring size and the width of its ring, in pixels at UI scale 1. The gap
-- is between rings, the padding around the row.
local RING_SIZE = 40
local RING_EDGE = 4
local RING_GAP  = 6
local PADDING   = 2

-- The extra spell's icon, and the least gap between it and a ring.
local SPELL_SIZE = 22
local SPELL_GAP  = 3

-- A spell icon is tucked between its ring and the next: centered on the
-- gap after its ring (SPELL_ALONG from the ring's center, along the row
-- or column), and moved in toward the row as far as SPELL_GAP from both
-- rings allows (SPELL_OUT from the row's center line). SPELL_STRIP is
-- how far it reaches past the rings' side, SPELL_END past the last ring
-- of a row or the first of a column.
local SPELL_ALONG = (RING_SIZE + RING_GAP) / 2
local SPELL_OUT   = math.ceil(math.sqrt(math.max(0,
	(RING_SIZE / 2 + SPELL_SIZE / 2 + SPELL_GAP) ^ 2 - SPELL_ALONG ^ 2)))
local SPELL_STRIP = SPELL_OUT + SPELL_SIZE / 2 - RING_SIZE / 2
local SPELL_END   = SPELL_ALONG + SPELL_SIZE / 2 - RING_SIZE / 2

-- Blizzard's round mask, used with these wrap modes on round icons in the
-- PvP UI and the reward track (PVPUITemplates.xml, RewardTrackTemplates.xml).
-- iLvLr's Modern style cuts its rings the same way.
local CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local MASK_WRAP   = "CLAMPTOBLACKADDITIVE"

-- How much of each side of a profession icon to leave out. Blizzard's
-- icons have a thin dark frame drawn into the image, which showed inside
-- the circle at its top and left edges; this keeps only the art.
local ICON_CROP = 0.07

-- The lowest alpha the icon and its black disc fade to. Modern fades
-- each part and the window stays at full alpha: with the Minimum alpha
-- setting at S, the icon and disc fade to ICON_FLOOR + (1 - ICON_FLOOR)
-- * S, from 0.5 to 1, and the track and fill to S, from 0 to 1. The
-- track and fill are full discs under the icon, so they fade further,
-- and the black disc, fading with the icon, hides them further still.
local ICON_FLOOR = 0.5

-- Blizzard's mouseover highlight, as on Legacy's buttons, cut round
-- for the spell icons.
local HIGHLIGHT = "Interface\\Buttons\\UI-Common-MouseHilight"

-- The empty ring, and the fill over it. D6 revisits the colors.
local TRACK_COLOR = { 0.3, 0.3, 0.3, 1 }
local FILL_COLOR  = { 0, 0.7, 0, 1 }

-- The row of rings, in the window. Created on the first draw.
local row
-- The rings, by profession name. Kept across updates and reused.
local rings = {}

-- A texture cut to a circle, inset from its frame's edges.
local function makeCircle(frame, layer, sublevel, inset)
	local tex = frame:CreateTexture(nil, layer, nil, sublevel)
	tex:SetPoint("TOPLEFT", inset, -inset)
	tex:SetPoint("BOTTOMRIGHT", -inset, inset)
	local mask = frame:CreateMaskTexture()
	mask:SetTexture(CIRCLE_MASK, MASK_WRAP, MASK_WRAP)
	mask:SetAllPoints(tex)
	tex:AddMaskTexture(mask)
	return tex
end

-- One profession's ring: a button the size of the ring, holding, from
-- the bottom up, the gray track, the fill, a black disc, and the
-- profession's icon on it. The disc and icon are smaller by the ring's
-- width, so the ring shows around them.
local function makeRing()
	local ring = CreateFrame("Button", nil, row)
	ring:SetSize(RING_SIZE, RING_SIZE)
	ring:RegisterForClicks("LeftButtonUp", "RightButtonUp")

	ring.track = makeCircle(ring, "BACKGROUND", 0, 0)
	ring.track:SetColorTexture(unpack(TRACK_COLOR))

	-- The fill is Blizzard's technique for its progress rings: a Cooldown
	-- frame, paused at the share to show, as the Delves companion's
	-- experience ring (Blizzard_DelvesCompanionConfiguration.lua:212-218).
	-- Reversed, the swipe covers the elapsed share, so it grows clockwise
	-- from the top. Its swipe texture is the round mask, so it draws a
	-- slice of a circle; the icon covers the middle.
	ring.fill = CreateFrame("Cooldown", nil, ring)
	ring.fill:SetAllPoints()
	ring.fill:SetReverse(true)
	ring.fill:SetHideCountdownNumbers(true)
	ring.fill:SetDrawEdge(false)
	ring.fill:SetDrawBling(false)
	ring.fill:SetSwipeTexture(CIRCLE_MASK)
	ring.fill:SetSwipeColor(unpack(FILL_COLOR))

	-- The icon sits on its own frame above the fill.
	local top = CreateFrame("Frame", nil, ring)
	top:SetAllPoints()
	top:SetFrameLevel(ring.fill:GetFrameLevel() + 1)
	ring.top = top
	ring.backing = makeCircle(top, "BACKGROUND", 0, RING_EDGE)
	ring.backing:SetColorTexture(0, 0, 0, 1)
	ring.icon = makeCircle(top, "ARTWORK", 0, RING_EDGE)
	ring.icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)

	ring:SetScript("OnEnter", function(self)
		ns.professionTooltip(self, self.info)
		ns.mouseOverEnter()
	end)
	ring:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
		ns.mouseOverLeave()
	end)
	ring:SetScript("OnClick", function(self, button)
		if button == "RightButton" then
			GameTooltip:Hide()
			ns.openTierMenu(self, self.info)
		else
			ns.toggleProfession(self.info.skillLine)
		end
	end)

	-- The extra spell's icon, a secure action button that casts the spell
	-- on a left-click, as Legacy's second button. Secure buttons can't be
	-- created, moved or shown in combat; ns.updateData, which draws, waits
	-- for combat to end. It sits on the row, anchored to its ring.
	local spell = CreateFrame("Button", nil, row, "SecureActionButtonTemplate")
	spell:SetSize(SPELL_SIZE, SPELL_SIZE)
	spell:RegisterForClicks("AnyUp", "AnyDown")
	spell:SetAttribute("type1", "spell")
	spell.icon = makeCircle(spell, "ARTWORK", 0, 0)
	spell.icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
	-- The HIGHLIGHT layer shows only while the mouse is over the button.
	local highlight = makeCircle(spell, "HIGHLIGHT", 0, 0)
	highlight:SetTexture(HIGHLIGHT)
	highlight:SetBlendMode("ADD")
	spell:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:ClearLines()
		GameTooltip:AddLine(self.spellName)
		GameTooltip:Show()
		ns.mouseOverEnter()
	end)
	spell:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
		ns.mouseOverLeave()
	end)
	ring.spell = spell
	return ring
end

-- Sets a ring to its profession: the icon, and the fill at the share of
-- the tier's max. An untrained tier, with a max of 0, is empty. A full
-- Cooldown would end and hide its swipe, so a full ring colors the track
-- instead.
local function setRing(ring, info)
	ring.info = info
	ring.icon:SetTexture(info.ringIcon)
	local share = 0
	if info.max > 0 then
		share = (info.rank + info.modifier) / info.max
	end
	if share >= 1 then
		ring.fill:Clear()
		ring.track:SetColorTexture(unpack(FILL_COLOR))
	else
		ring.track:SetColorTexture(unpack(TRACK_COLOR))
		CooldownFrame_SetDisplayAsPercentage(ring.fill, share)
	end
end

-- Places a ring's spell icon, tucked beside it: on the first side,
-- above a row or right of a column, or the opposite one, and shifted
-- toward the next ring (after: right in a row, down in a column) or the
-- previous one (before). Shown only for a profession with an extra
-- spell.
local function placeSpell(ring, info, vertical, opposite, before)
	local spell = ring.spell
	local out = opposite and -SPELL_OUT or SPELL_OUT
	local along = before and -SPELL_ALONG or SPELL_ALONG
	spell:ClearAllPoints()
	if vertical then
		spell:SetPoint("CENTER", ring, "CENTER", out, -along)
	else
		spell:SetPoint("CENTER", ring, "CENTER", along, out)
	end
	spell.spellName = info.spellName
	spell:SetAttribute("spell", info.spellName)
	spell.icon:SetTexture(info.spellIcon)
	spell:SetShown(info.spellName ~= nil)
end

-- Draws a ring per profession in ns.updateData's order, left to right in
-- a row or top to bottom in a column, with the spell icons beside them,
-- hides the rings of the professions not drawn, and sizes the window to
-- fit. The spell icons' strip takes room only when a profession drawn
-- has one, and the end only when its end ring has one: the last ring
-- for after, the first for before. With no ring the window keeps one
-- ring's size, so Edit Mode can still find it.
local function draw(entries)
	local vertical = shSettings.options.orientation == "vertical"
	local position = shSettings.options.spellPosition
	local opposite = position == "oppositeAfter" or position == "oppositeBefore"
	local before = position == "before" or position == "oppositeBefore"
	local strip = 0
	for _, info in ipairs(entries) do
		if info.spellName then
			strip = SPELL_STRIP
			break
		end
	end
	local endRing = before and entries[1] or entries[#entries]
	local hang = (endRing and endRing.spellName) and SPELL_END or 0
	-- Room above or left of the rings moves them over: the strip above a
	-- row or left of an opposite column, the end before the first ring.
	-- Room below or right needs no move.
	local stripFirst = 0
	if vertical == opposite then
		stripFirst = strip
	end
	local hangFirst = before and hang or 0
	local shiftX, shiftY = hangFirst, stripFirst
	if vertical then
		shiftX, shiftY = stripFirst, hangFirst
	end
	local shown = {}
	for i, info in ipairs(entries) do
		local ring = rings[info.profName]
		if not ring then
			ring = makeRing()
			rings[info.profName] = ring
		end
		setRing(ring, info)
		local offset = (i - 1) * (RING_SIZE + RING_GAP)
		ring:ClearAllPoints()
		if vertical then
			ring:SetPoint("TOPLEFT", row, "TOPLEFT", PADDING + shiftX, -PADDING - shiftY - offset)
		else
			ring:SetPoint("TOPLEFT", row, "TOPLEFT", PADDING + shiftX + offset, -PADDING - shiftY)
		end
		placeSpell(ring, info, vertical, opposite, before)
		shown[info.profName] = true
	end
	for name, ring in pairs(rings) do
		ring:SetShown(shown[name] == true)
		if not shown[name] then
			ring.spell:Hide()
		end
	end
	local count = math.max(#entries, 1)
	local long = 2 * PADDING + count * RING_SIZE + (count - 1) * RING_GAP + hang
	local short = 2 * PADDING + RING_SIZE + strip
	if vertical then
		ns.frame:SetSize(short, long)
	else
		ns.frame:SetSize(long, short)
	end
end

-- Switching to Modern: only the row shows, with no backdrop or title bar.
local function show()
	if not row then
		row = CreateFrame("Frame", nil, ns.frame)
		row:SetAllPoints()
	end
	row:Show()
end

local function hide()
	if row then
		row:Hide()
	end
end

-- Fades each ring's icon and its spell icon and, further, its track and
-- fill. The spell icon's texture fades, not the secure button, which
-- stays untouched in combat. Bars.lua
-- calls this after each draw, so new rings take the current fade.
local function setFade(amount)
	local minAlpha = shSettings.options.shalpha
	local iconFaded = ICON_FLOOR + (1 - ICON_FLOOR) * minAlpha
	local iconAlpha = 1 - (1 - iconFaded) * amount
	local ringAlpha = 1 - (1 - minAlpha) * amount
	for _, ring in pairs(rings) do
		ring.top:SetAlpha(iconAlpha)
		ring.spell.icon:SetAlpha(iconAlpha)
		ring.track:SetAlpha(ringAlpha)
		ring.fill:SetAlpha(ringAlpha)
	end
end

ns.layouts.modern = { show = show, hide = hide, draw = draw, setFade = setFade }
