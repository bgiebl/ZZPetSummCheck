------------------------------------------------------------
-- ICON MENU MODULE ----------------------------------------
-- This file is part of the icon_sel directory
-- Copyright (c) 2024 Yuukaa96 - All Rights Reserved
-- See icon_sel/LICENSE.txt for details
------------------------------------------------------------
local Plugin = ZZPetSummCheck
if not Plugin then
	return
end

local Variables = Plugin.Variables
local ApplyFn = Plugin.Config.Apply
local DEFAULT_ICON = Plugin.System.Icon or "Interface/Addons/ZZPetSummCheck/graphics/default_icon.png"
local ICONS = ZZPSC_Icons or {}
local IconMenuState = Plugin.IconMenu or {}

IconMenuState.Page = IconMenuState.Page or 0
IconMenuState.ButtonsPerPage = IconMenuState.ButtonsPerPage or 56
IconMenuState.Arranged = IconMenuState.Arranged or false

local function StartIndex()
	return IconMenuState.Page * IconMenuState.ButtonsPerPage
end

local function Arrange()
	if IconMenuState.Arranged then
		return
	end
	local anchorParent = _G["ZZPSC_IconGrid"]
	if not anchorParent then
		return
	end
	for i = 1, IconMenuState.ButtonsPerPage do
		local button = _G["ZZPSC_Icon"..i]
		if button then
			button:ClearAllAnchors()
			if i == 1 then
				button:SetAnchor("TOPLEFT", "TOPLEFT", anchorParent, 0, 0)
			elseif i <= 7 then
				button:SetAnchor("LEFT", "RIGHT", "ZZPSC_Icon"..(i-1), 4, 0)
			else
				button:SetAnchor("TOPLEFT", "BOTTOMLEFT", "ZZPSC_Icon"..(i-7), 0, 6)
			end
		end
	end
	IconMenuState.Arranged = true
end

local function UpdatePageLabel()
	local label = _G["ZZPSC_PageLabel"]
	if not label then
		return
	end
	local totalPages = #ICONS > 0 and math.ceil(#ICONS / IconMenuState.ButtonsPerPage) or 1
	if totalPages < 1 then
		totalPages = 1
	end
	label:SetText(string.format("(%d/%d)", IconMenuState.Page + 1, totalPages))
end

local function Update()
	Arrange()
	for i = 1, IconMenuState.ButtonsPerPage do
		local button = _G["ZZPSC_Icon"..i]
		if button then
			local texture = _G["ZZPSC_Icon"..i.."Icon"]
			local index = StartIndex() + i
			local iconKey = ICONS[index]
			if iconKey then
				local path = string.format("Interface/%s.png", iconKey)
				if texture then
					texture:SetTexture(path)
				end
				button:Enable()
				button:SetChecked((Variables.IconPath or DEFAULT_ICON) == path)
			else
				if texture then
					texture:SetTexture(nil)
				end
				button:SetChecked(false)
				button:Disable()
			end
		end
	end
	UpdatePageLabel()
end

function ZZPSC_OpenIconMenu()
	IconMenuState.Page = 0
	IconMenuState.Arranged = false
	Update()
	if ZZPSC_IconSelection then
		-- Ensure frame is on top and properly configured
		ZZPSC_IconSelection:SetFrameStrata("DIALOG")
		ZZPSC_IconSelection:SetFrameLevel(100)
		ZZPSC_IconSelection:Show()
	end
end

function ZZPSC_SelectIcon(this)
	if not this then
		return
	end
	local id = this:GetID()
	local index = StartIndex() + id
	local iconKey = ICONS[index]
	if not iconKey then
		return
	end
	local path = string.format("Interface/%s.png", iconKey)
	ApplyFn.IconPath(nil, path)
	Update()
end

function ZZPSC_SwapPageFwd()
	if (IconMenuState.Page + 1) * IconMenuState.ButtonsPerPage < #ICONS then
		IconMenuState.Page = IconMenuState.Page + 1
		Update()
	end
end

function ZZPSC_SwapPageBwd()
	if IconMenuState.Page > 0 then
		IconMenuState.Page = IconMenuState.Page - 1
		Update()
	end
end

Plugin.IconMenu = IconMenuState
return IconMenuState

