------------------------------------------------------------
-- ZZPETSUMMCHECK ------------------------------------------
-- CREATED BY CURSOR ASSISTANT ------------------------------
------------------------------------------------------------
-- RELEASED UNDER CREATIVE COMMONS BY-NC-ND 3.0 ------------
-- http://www.creativecommons.org/licenses/by-nc-nd/3.0/ ---
------------------------------------------------------------
-- DISCLAIMER: ---------------------------------------------
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ---
-- ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT ---------
-- LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS ---
-- FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO -----
-- EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE --
-- FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN ---
-- AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING -------
-- FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE --
-- USE OR OTHER DEALINGS IN THE SOFTWARE. ------------------
------------------------------------------------------------
ZZPetSummCheck_Config = ZZPetSummCheck_Config or {}
SaveVariablesPerCharacter("ZZPetSummCheck_Config")
if not ZZIB or ZZIB.GetBuildNumber() < 20140409164507 then
	return
end


local VERSION = string.match("1.0.0", "^v?[%d+.]+....$") or DEV_BUILD or "Build: 2025-11-10T00:00:00Z"
local ROOT = "Interface/Addons/ZZPetSummCheck"

local loc, GetLocale = ZZLibrary.LoadLocales(ROOT.."/locales", "BASE")

local SLOT_ITEMS = {}
local MAX_PET_SLOTS = 6
for slot = 1, MAX_PET_SLOTS do
	SLOT_ITEMS[slot] = string.format("Slot %02d", slot)
end
local DEFAULT_ICON = ROOT.."/graphics/default_icon.png"
local SETTINGS_DEFAULT_ICON = ROOT.."/graphics/default_icon_with_border.png"

ZZPetSummCheck = {
	System = {
		Name = "ZZPetSummCheck",
		Path = ROOT,
		Icon = SETTINGS_DEFAULT_ICON,
		Version = VERSION,
		Author = "Xcalmx, Yuukaa96",
		Debug = false,
		StandartsSet = false,
	},
	Locales = loc,
	Locale = {},
	Variables = {},
	Data = {
		LevelExp = {},
	},
	Tools = {},
	Details = {
		ShowName = true,
		ShowLevel = true,
		ShowStatus = true,
		ShowLoyalty = true,
		ShowHunger = true,
		ShowExperience = true,
		ShowTalent = true,
		ShowTraining = true,
	},
	Settings = {
		{
			Name = "PetStatus",
			Default = true,
			Type = "CheckButton",
		},
		{
			Name = "PetSlot",
			Default = 1,
			Type = "DropDown",
			Items = SLOT_ITEMS,
		},
		{
			Name = "OpenIconMenu",
			Type = "Action",
			Icon = "interface/mainmenuframe/mainpopupbutton-icon-system.tga",
		},
		{
			Name = "TooltipDetails",
			Type = "Action",
			Icon = "interface/mainmenuframe/mainpopupbutton-icon-system.tga",
		},
		{
			Name = "IconPath",
			Default = "",
			Type = "EditBox",
			UpdateMode = "Explicit",
			Visible = false,
		},
	},
Config = {
	Apply = {},
	Details = {},
},
	Core = {
		UpdateTooltip = {},
		UpdateLabel = {},
	},
}

------------------------------------------------------------
-- NAMESPACE DEFINITIONS -----------------------------------
------------------------------------------------------------
local Plugin = ZZPetSummCheck
local Lib = ZZLibrary
local ZZIB = ZZIB
local System = Plugin.System
local Locales = Plugin.Locales
local Locale = Plugin.Locale
local Variables = Plugin.Variables
local Data = Plugin.Data
local Settings = Plugin.Settings
local Config = Plugin.Config
local ApplyFn = Config.Apply
local Core = Plugin.Core
local UpdateTooltip = Core.UpdateTooltip
local UpdateLabel = Core.UpdateLabel
local ICONS = ZZPSC_Icons or {}
local LevelExp = Data and Data.LevelExp or {}
local DetailDefaults = Plugin.Details or {}
local DetailConfig = ZZPetSummCheck_Config.Details or {}

local function LoadLevelExpTable()
	if next(LevelExp) then
		return
	end

	local ok, expTable = pcall(dofile, ROOT.."/data/lvl_exp.lua")
	if ok and type(expTable) == "table" then
		Data.LevelExp = expTable
		LevelExp = expTable
	else
		LevelExp = {}
	end
end
LoadLevelExpTable()

if type(DetailDefaults) == "table" then
	for key, defaultValue in pairs(DetailDefaults) do
		if DetailConfig[key] == nil then
			DetailConfig[key] = defaultValue
		end
	end
end
ZZPetSummCheck_Config.Details = DetailConfig

if ZZPetSummCheck_Config.AutoExchangeEnhancementPotions == nil then
	ZZPetSummCheck_Config.AutoExchangeEnhancementPotions = false
end
if ZZPetSummCheck_Config.ShowAutoExchangeToggle == nil then
	ZZPetSummCheck_Config.ShowAutoExchangeToggle = true
end
if ZZPetSummCheck_Config.ShowAutoExchangeToggle == false then
	ZZPetSummCheck_Config.AutoExchangeEnhancementPotions = false
end
if ZZPetSummCheck_Config.SkipCapWarning == nil then
	ZZPetSummCheck_Config.SkipCapWarning = false
end
if ZZPetSummCheck_Config.AutoBuyPetFood == nil then
	ZZPetSummCheck_Config.AutoBuyPetFood = false
end

------------------------------------------------------------
-- PERFORMANCE LOCALS --------------------------------------
------------------------------------------------------------
local string = string
local tonumber = tonumber
local pairs = pairs
local math = math
local ipairs = ipairs

------------------------------------------------------------
-- CONSTANTS -----------------------------------------------
------------------------------------------------------------

local BTN_PET_STATUS = "ZZPetSummCheck_PetStatus"
local BUTTONS = {}
local BAG_SLOT_MAX = 180
local FOOD_LOYALTY_NAME = TEXT("Sys204510_name")
local FOOD_HUNGER_NAME = TEXT("Sys204925_name")
local FOOD_LOYALTY_ID = 204510
local FOOD_HUNGER_ID = 204925
local FOOD_MILLER_CAKE_NAME = TEXT("Sys204791_name")
local FOOD_MILLER_CAKE_ID = 204791
local GOLD_EGG_ITEM_NAME = TEXT("Sys204792_name")
local GOLD_EGG_ITEM_ID = 204792
local POWER_POTION_ITEM_NAME = TEXT("Sys204235_name")
local POWER_POTION_ITEM_ID = 204235
local MILLER_TRAINING_PER_ITEM = 1
local GOLD_EGG_TRAINING_PER_ITEM = 50
local POWER_POTION_TRAINING_PER_ITEM = 500
local PET_TALENT_MAX = 10000
local PET_TRAINING_MAX = 10000

Plugin.Constants = Plugin.Constants or {}
Plugin.Constants.BAG_SLOT_MAX = BAG_SLOT_MAX
Plugin.Constants.PET_TRAINING_MAX = PET_TRAINING_MAX
Plugin.Constants.FOOD_MILLER_CAKE_ID = FOOD_MILLER_CAKE_ID
Plugin.Constants.GOLD_EGG_ITEM_ID = GOLD_EGG_ITEM_ID
Plugin.Constants.POWER_POTION_ITEM_ID = POWER_POTION_ITEM_ID
Plugin.Constants.POWER_POTION_ITEM_NAME = POWER_POTION_ITEM_NAME
Plugin.Constants.FOOD_LOYALTY_ITEM_ID = FOOD_LOYALTY_ID
Plugin.Constants.FOOD_HUNGER_ITEM_ID = FOOD_HUNGER_ID
Plugin.Constants.SETTINGS_DEFAULT_ICON = SETTINGS_DEFAULT_ICON

local FEED_CONFIGS = {
	Miller = {
		itemId = FOOD_MILLER_CAKE_ID,
		feedItemName = FOOD_MILLER_CAKE_NAME,
		itemName = FOOD_MILLER_CAKE_NAME,
		trainingPerItem = MILLER_TRAINING_PER_ITEM,
		warningLocale = "BUTTON_FEED_MILLER_WARNING",
		summaryLocale = "MILLER_FEED_SUMMARY",
	},
	GoldEgg = {
		itemId = GOLD_EGG_ITEM_ID,
		feedItemName = GOLD_EGG_ITEM_NAME,
		itemName = GOLD_EGG_ITEM_NAME,
		trainingPerItem = GOLD_EGG_TRAINING_PER_ITEM,
		warningLocale = "BUTTON_GOLDEGG_WARNING",
		summaryLocale = "GOLDEGG_FEED_SUMMARY",
	},
	PowerPotion = {
		itemId = POWER_POTION_ITEM_ID,
		feedItemName = POWER_POTION_ITEM_NAME,
		itemName = POWER_POTION_ITEM_NAME,
		trainingPerItem = POWER_POTION_TRAINING_PER_ITEM,
		warningLocale = "BUTTON_POWERPOTION_WARNING",
		summaryLocale = "POWERPOTION_FEED_SUMMARY",
	},
}

Plugin.FeedConfigs = FEED_CONFIGS
Core.Feed = Core.Feed or {}
Core.Feed.Configs = FEED_CONFIGS

local feedModulePath = ROOT.."/feed.lua"
local feedOk, feedErr = pcall(dofile, feedModulePath)
if not feedOk then
	Lib.Print(string.format("|cffff0000Failed to load feed module: %s|r", tostring(feedErr)), System, true)
end

local iconMenuPath = ROOT.."/icon_sel/icon_menu.lua"
local iconOk, iconErr = pcall(dofile, iconMenuPath)
if not iconOk then
	Lib.Print(string.format("|cffff0000Failed to load icon menu module: %s|r", tostring(iconErr)), System, true)
end

local autoExchangePath = ROOT.."/auto_exchange.lua"
local autoOk, autoErr = pcall(dofile, autoExchangePath)
if not autoOk then
	Lib.Print(string.format("|cffff0000Failed to load auto exchange module: %s|r", tostring(autoErr)), System, true)
end
local autoBuyPath = ROOT.."/auto_buy.lua"
local autoBuyOk, autoBuyErr = pcall(dofile, autoBuyPath)
if not autoBuyOk then
	Lib.Print(string.format("|cffff0000Failed to load auto buy module: %s|r", tostring(autoBuyErr)), System, true)
end

local DETAIL_OPTIONS = {
	{Key = "ShowName", Locale = "DETAIL_NAME"},
	{Key = "ShowLevel", Locale = "DETAIL_LEVEL"},
	{Key = "ShowStatus", Locale = "DETAIL_STATUS"},
	{Key = "ShowLoyalty", Locale = "DETAIL_LOYALTY"},
	{Key = "ShowHunger", Locale = "DETAIL_HUNGER"},
	{Key = "ShowExperience", Locale = "DETAIL_EXPERIENCE"},
	{Key = "ShowTalent", Locale = "DETAIL_TALENT"},
	{Key = "ShowTraining", Locale = "DETAIL_TRAINING"},
}

function Locale.Get(key)
	return Plugin.Locales[key] or key
end

table.insert(Settings, {
	Name = "ShowAutoExchangeToggle",
	Default = true,
	Type = "CheckButton",
	Title = Locale.Get("AUTO_EXCHANGE_SETTING_LABEL"),
	Description = {Locale.Get("AUTO_EXCHANGE_SETTING_DESC")},
})
table.insert(Settings, {
	Name = "SkipCapWarning",
	Default = false,
	Type = "CheckButton",
	Title = Locale.Get("SKIP_CAP_WARNING_LABEL"),
	Description = {Locale.Get("SKIP_CAP_WARNING_DESC")},
})
table.insert(Settings, {
	Name = "AutoBuyPetFood",
	Default = false,
	Type = "CheckButton",
	Title = Locale.Get("AUTO_BUY_PET_FOOD_LABEL"),
	Description = {Locale.Get("AUTO_BUY_PET_FOOD_DESC")},
})
local function EnsureConfigDefaults()
	for _, setting in ipairs(Settings) do
		if setting.Default ~= nil and ZZPetSummCheck_Config[setting.Name] == nil then
			ZZPetSummCheck_Config[setting.Name] = setting.Default
		end
	end
	SaveVariablesPerCharacter("ZZPetSummCheck_Config")
end
for _, setting in ipairs(Settings) do
	if setting.Name == "OpenIconMenu" then
		setting.Description = {Locale.Get("OPENICONMENU_DESC")}
		setting.Click = function()
			Core.OpenIconMenu()
		end
	elseif setting.Name == "TooltipDetails" then
		setting.Description = {Locale.Get("DETAILS_SUBMENU")}
		setting.Icon = setting.Icon or "interface/mainmenuframe/mainpopupbutton-icon-system.tga"
		setting.Click = function()
			Core.OpenDetailsMenu()
		end
	end
end

local function FeedSingleItem(slot, itemName)
	if type(GetPetFeedItem) ~= "function" or type(SetPetFeedItem) ~= "function" then
		return false
	end

	local feedCount = GetPetFeedItem(-1) or 0
	if feedCount <= 0 then
		return false
	end

	for idx = 1, feedCount do
		SetPetFeedItem(idx)
		if GetPetFeedFoodItem() == itemName then
			FeedPet(slot)
			ClearPetFeedItem()
			return true
		end
	end

	ClearPetFeedItem()
	return false
end

local function FeedPetUsingItem(slot, itemName, count)
	if not count or count <= 0 then
		return true
	end

	local fedAny = false
	for _ = 1, count do
		if not FeedSingleItem(slot, itemName) then
			return fedAny
		end
		fedAny = true
	end

	return fedAny
end

local function EscapePercentSymbols(text)
	if type(text) ~= "string" then
		return ""
	end
	return text:gsub("%%", "%%%%")
end

local function IsDetailEnabled(key)
	local value = DetailConfig[key]
	if value == nil then
		if type(DetailDefaults) == "table" then
			return DetailDefaults[key] ~= false
		end
		return true
	end
	return value
end

function Core.BuildTooltipDetailsDropdown()
	local dropdown = {
		{
			Title = "< "..TEXT("UI_GUILDHOUSEBUILDING_BACK"),
			Icon = "interface/mainmenuframe/mainpopupbutton-icon-close.tga",
			Click = function()
				awsmDropdown.Back()
			end,
			Type = "Button",
		},
	}
	for _, option in ipairs(DETAIL_OPTIONS) do
		table.insert(dropdown, {
			Title = Locale.Get(option.Locale),
			Type = "CheckButton",
			Value = function() return IsDetailEnabled(option.Key) end,
			Callback = function(_, newValue)
				DetailConfig[option.Key] = newValue
				ZZPetSummCheck_Config.Details = DetailConfig
				Core.UpdatePet()
			end,
		})
	end
	return dropdown
end

function Core.UpdateDetailSettingsDropdown()
	-- no-op kept for legacy compatibility
end

------------------------------------------------------------
-- CORE INITIALIZATION -------------------------------------
------------------------------------------------------------

function Core.Init()
	Lib.Print(Locale.Get("INITSTART"), System, true)
	EnsureConfigDefaults()
	if type(ZZPetSummCheck_Config["IconPath"]) ~= "string" then
		ZZPetSummCheck_Config["IconPath"] = ""
	end
	if ZZPetSummCheck_Config["IconPath"] ~= "" then
		Variables.IconPath = ZZPetSummCheck_Config["IconPath"]
	else
		Variables.IconPath = DEFAULT_ICON
	end
	Core.UpdateDetailSettingsDropdown()
	Core.InitButtons()
	Config.ApplyAll()
	Core.UpdateIcon()

	ZZIB.Plugins.Add({
		Name = System.Name,
		Icon = System.Icon,
		Version = System.Version,
		Click = function()
			Core.UpdateDetailSettingsDropdown()
			awsmDropdown.BuildConfig(Settings, Locales, ZZPetSummCheck_Config, ApplyFn, true)
		end,
		Tooltip = {
			Locale.Get("PLUGIN_DESC"),
			"|cffaaaaaa"..Locale.Get("AUTHOR")..System.Author.."|r",
			"|cffaaaaaa"..Locale.Get("TRANSLATOR").."|r",
		}
	})
	local autoExchange = Core.AutoExchange
	if autoExchange and autoExchange.SetEnabled then
		autoExchange.SetEnabled(ZZPetSummCheck_Config.AutoExchangeEnhancementPotions)
	end
	local autoBuy = Core.AutoBuyPetFood
	if autoBuy and autoBuy.SetEnabled then
		autoBuy.SetEnabled(ZZPetSummCheck_Config.AutoBuyPetFood == true)
	end
	Lib.Print(Locale.Get("INITDONE"), System, true)
end

function Core.InitButtons()
	BUTTONS = {
		PetStatus = {
			Name = BTN_PET_STATUS,
			Icon = DEFAULT_ICON,
			Tooltip = {
				Title = Locale.Get("TOOLTIP_TITLE"),
				Content = {
					Locale.Get("TOOLTIP_CONTENT"),
				},
			},
			Click = {
				["LBUTTON"] = function()
					Core.HandleLeftClick()
				end,
				["RBUTTON"] = function()
					Core.OpenStatusDropdown()
				end,
			},
			Events = {
				["PET_FRAME_UPDATE"] = Core.UpdatePet,
				["PET_SUMMON_SUCCEED"] = Core.UpdatePet,
				["PET_RETURN_SUCCEED"] = Core.UpdatePet,
				["PLAYER_PET_CHANGED"] = Core.UpdatePet,
			},
			Timers = {
				[BTN_PET_STATUS] = {
					Delay = 1,
					Script = Core.UpdatePet,
				},
			},
			ScriptEnter = UpdateTooltip.PetStatus,
			ActivateCall = Core.UpdatePet,
		},
	}

	for name, template in pairs(BUTTONS) do
		ApplyFn[name] = function()
			ZZIB.Tools.ApplyButtonActive(name, template, ZZPetSummCheck_Config, Locale.Get)
		end
	end
end

function Core.UpdateAllLabel()
	for _, fn in pairs(UpdateLabel) do
		fn(true)
	end
end

------------------------------------------------------------
-- APPLY CONFIGURATION -------------------------------------
------------------------------------------------------------

function Config.ApplyAll()
	for _, fn in pairs(ApplyFn) do
		fn()
	end
end

function ApplyFn.PetSlot(_, newValue)
	local slot = tonumber(newValue) or tonumber(ZZPetSummCheck_Config["PetSlot"]) or 1
	if slot < 1 then
		slot = 1
	elseif slot > MAX_PET_SLOTS then
		slot = MAX_PET_SLOTS
	end
	ZZPetSummCheck_Config["PetSlot"] = slot
	Variables.SelectedSlot = slot
	Core.UpdatePet()
end
function ApplyFn.IconPath(_, newValue)
	if newValue ~= nil and ZZPetSummCheck_Config["IconPath"] ~= newValue then
		ZZPetSummCheck_Config["IconPath"] = newValue
		SaveVariablesPerCharacter("ZZPetSummCheck_Config")
	end
	local stored = ZZPetSummCheck_Config["IconPath"]
	if stored == nil then
		stored = ""
	end
	if stored == "" then
		Variables.IconPath = DEFAULT_ICON
	else
		Variables.IconPath = stored
	end
	Core.UpdateIcon()
end

function ApplyFn.ShowAutoExchangeToggle(_, newValue)
	local enabled
	if newValue == nil then
		enabled = ZZPetSummCheck_Config.ShowAutoExchangeToggle ~= false
	else
		enabled = newValue == true or newValue == 1
	end
	ZZPetSummCheck_Config.ShowAutoExchangeToggle = enabled
	if not enabled then
		ZZPetSummCheck_Config.AutoExchangeEnhancementPotions = false
		local autoExchange = Core.AutoExchange
		if autoExchange and autoExchange.SetEnabled then
			autoExchange.SetEnabled(false)
		end
	end
	SaveVariablesPerCharacter("ZZPetSummCheck_Config")
end

function ApplyFn.SkipCapWarning(_, newValue)
	if newValue == nil then
		newValue = ZZPetSummCheck_Config.SkipCapWarning
	end
	ZZPetSummCheck_Config.SkipCapWarning = newValue == true or newValue == 1
	SaveVariablesPerCharacter("ZZPetSummCheck_Config")
end

function ApplyFn.AutoBuyPetFood(_, newValue)
	local enabled
	if newValue == nil then
		enabled = ZZPetSummCheck_Config.AutoBuyPetFood == true
	else
		enabled = newValue == true or newValue == 1
	end
	ZZPetSummCheck_Config.AutoBuyPetFood = enabled
	local autoBuy = Core.AutoBuyPetFood
	if autoBuy and autoBuy.SetEnabled then
		autoBuy.SetEnabled(enabled)
	end
	SaveVariablesPerCharacter("ZZPetSummCheck_Config")
end

------------------------------------------------------------
-- BUTTON BEHAVIOUR ----------------------------------------
------------------------------------------------------------

function Core.UpdatePet()
	local slot = tonumber(ZZPetSummCheck_Config["PetSlot"]) or 1
	if slot < 1 or slot > MAX_PET_SLOTS then
		slot = 1
	end
	Variables.SelectedSlot = slot

	local hasPet = slot and GetPetItemName and GetPetItemName(slot)
	if hasPet then
		Variables.PetName = hasPet
	else
		Variables.PetName = nil
	end

	UpdateLabel.PetStatus()
	Core.UpdateIcon()
end

function Core.FeedPetToFull(slot)
	local success = true

	local loyalty = GetPetItemAbility and GetPetItemAbility(slot, "LOYAL") or 0
	if loyalty < 100 then
		if not FeedPetUsingItem(slot, FOOD_LOYALTY_NAME, 100 - loyalty) then
			success = false
		end
	end

	local hunger = GetPetItemAbility and GetPetItemAbility(slot, "HUNGER") or 0
	if hunger < 100 then
		local needed = math.ceil((100 - hunger) / 10)
		if needed > 0 and not FeedPetUsingItem(slot, FOOD_HUNGER_NAME, needed) then
			success = false
		end
	end

	return success
end

function Core.HandleLeftClick()
	local slot = Variables.SelectedSlot or 1
	if not GetPetItemName or not GetPetItemName(slot) then
		return
	end

	if IsPetSummoned and IsPetSummoned(slot) then
		ReturnPet(slot)
		Core.UpdatePet()
		return
	end

	local fed = Core.FeedPetToFull(slot)
	if not fed and DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage(TEXT("SYS_ITEM_NOT_FIND"))
	end

	SummonPet(slot)
	Core.UpdatePet()
end

function UpdateLabel.PetStatus(forceUpdate)
	local Button = ZZIB.Buttons.List[BTN_PET_STATUS]
	if not Button then return end

	local text = "|cffff0000"..Locale.Get("LABEL_NO_PET").."|r"
	Variables.PetLevel = 0
	Variables.PetLoyalty = 0
	Variables.PetHunger = 0
	Variables.PetSummoned = false
	Variables.PetExperience = 0
	Variables.PetTalent = 0
	Variables.PetTraining = 0
	if Variables.PetName then
		local slot = Variables.SelectedSlot or 1
		local loyalty = GetPetItemAbility and GetPetItemAbility(slot, "LOYAL") or 0
		local hunger = GetPetItemAbility and GetPetItemAbility(slot, "HUNGER") or 0
		local summoned = IsPetSummoned and IsPetSummoned(slot)
		Variables.PetLevel = GetPetItemLevel and GetPetItemLevel(slot) or 0
		Variables.PetLoyalty = loyalty
		Variables.PetHunger = hunger
		Variables.PetSummoned = summoned or false
		Variables.PetExperience = GetPetItemExperience and GetPetItemExperience(slot) or 0
		Variables.PetTalent = GetPetItemSkillPoint and GetPetItemSkillPoint(slot) or 0
		Variables.PetTraining = GetPetItemAbility and GetPetItemAbility(slot, "UNDERGO") or 0
		local isWellFed = summoned and loyalty >= 90 and hunger >= 90
		local color = isWellFed and "|cff00ff00" or "|cffff0000"
		text = string.format(Locale.Get("LABEL_WITH_NAME"), color..Variables.PetName.."|r")
	end

	if Button.Value ~= text or forceUpdate then
		Button.Value = text
		ZZIB.Buttons.UpdateText(BTN_PET_STATUS, text)
	end
end

function UpdateTooltip.PetStatus()
	Core.UpdatePet()

	local slot = Variables.SelectedSlot or 1
	if Variables.PetName then
		local content = {}
		if IsDetailEnabled("ShowName") then
			table.insert(content, {Locale.Get("TOOLTIP_PET_NAME"), Variables.PetName})
		end
		if IsDetailEnabled("ShowLevel") then
			table.insert(content, {Locale.Get("TOOLTIP_PET_LEVEL"), Variables.PetLevel or 0})
		end
		if IsDetailEnabled("ShowStatus") then
			local statusLabel = Variables.PetSummoned and Locale.Get("TOOLTIP_PET_SUMMONED") or Locale.Get("TOOLTIP_PET_RETURNED")
			table.insert(content, {Locale.Get("TOOLTIP_PET_SUMMONSTATUS"), statusLabel})
		end
		if IsDetailEnabled("ShowLoyalty") then
			local loyaltyPercent = string.format("%d / 100", Variables.PetLoyalty or 0)
			table.insert(content, {Locale.Get("TOOLTIP_PET_LOYALITY"), loyaltyPercent})
		end
		if IsDetailEnabled("ShowHunger") then
			local hungerPercent = string.format("%d / 100", Variables.PetHunger or 0)
			table.insert(content, {Locale.Get("TOOLTIP_PET_HUNGER"), hungerPercent})
		end
		if IsDetailEnabled("ShowExperience") then
			local petLevel = Variables.PetLevel or 0
			local nextLevelExp = 0
			local currentExp = Variables.PetExperience or 0
			local experienceLine
			
			if petLevel > 0 and petLevel < 100 and LevelExp and type(LevelExp) == "table" then
				nextLevelExp = LevelExp[petLevel] or 0
				local expPercent = nextLevelExp > 0 and (currentExp / nextLevelExp * 100) or 0
				experienceLine = string.format("%d / %d (%.2f%%)", currentExp, nextLevelExp, expPercent)
			elseif petLevel == 100 then
				experienceLine = string.format("%d (Max Level)", currentExp)
			else
				experienceLine = string.format("%d / --", currentExp)
			end
			
			table.insert(content, {Locale.Get("TOOLTIP_PET_EXPERIENCE"), experienceLine})
		end
		if IsDetailEnabled("ShowTalent") then
			local currentTalent = Variables.PetTalent or 0
			local talentPercent = (currentTalent / PET_TALENT_MAX) * 100
			local talentLine = string.format("%d / %d (%.2f%%)", currentTalent, PET_TALENT_MAX, talentPercent)
			table.insert(content, {Locale.Get("TOOLTIP_PET_TALENT"), talentLine})
		end
		if IsDetailEnabled("ShowTraining") then
			local currentTraining = Variables.PetTraining or 0
			local trainingPercent = (currentTraining / PET_TRAINING_MAX) * 100
			local trainingLine = string.format("%d / %d (%.2f%%)", currentTraining, PET_TRAINING_MAX, trainingPercent)
			table.insert(content, {Locale.Get("TOOLTIP_PET_TRAINING"), trainingLine})
		end
		local feedHint
		if Variables.PetSummoned then
			feedHint = Locale.Get("TOOLTIP_ACTION_RETURN")
		else
			feedHint = Locale.Get("TOOLTIP_ACTION_SUMMON")
		end

		local tooltip = {
			Title = Locale.Get("TOOLTIP_TITLE"),
			Content = content,
			Width = 100,
		}
		if #content > 0 then
			table.insert(tooltip.Content, true)
		end
		table.insert(tooltip.Content, feedHint)
		local loyaltyName = FOOD_LOYALTY_NAME or ""
		local hungerName = FOOD_HUNGER_NAME or ""
		local requirementText = string.format("%s,\n%s", loyaltyName, hungerName)
		table.insert(tooltip.Content, {Locale.Get("TOOLTIP_ACTION_FEED_REQUIREMENT"), requirementText})
		ZZIB.Buttons.UpdateTooltip(BTN_PET_STATUS, tooltip)
	else
		local tooltip = {
			Title = Locale.Get("TOOLTIP_TITLE"),
			Content = {
				{"|cffffd700"..Locale.Get("TOOLTIP_PET_SLOT").."|r", "|cffffffff"..string.format(Locale.Get("TOOLTIP_SLOT_VALUE"), slot).."|r"},
				"|cffff0000"..Locale.Get("TOOLTIP_NO_PET").."|r",
			},
			Width = 100,
		}
		ZZIB.Buttons.UpdateTooltip(BTN_PET_STATUS, tooltip)
	end
end

------------------------------------------------------------
-- EVENT REGISTRATION --------------------------------------
------------------------------------------------------------

Lib.Event.Register("ZZIB_INITDONE", Core.Init, "ZZPetSummCheck_Init")
Lib.Event.Register("ZZIB_NEEDREDRAW", Core.UpdateAllLabel, "ZZPetSummCheck_UpdateAllLabel")

------------------------------------------------------------
-- ICON HANDLING -------------------------------------------
------------------------------------------------------------
function Core.UpdateIcon()
	local Button = ZZIB.Buttons.List[BTN_PET_STATUS]
	if Button then
		ZZIB.Buttons.UpdateIcon(BTN_PET_STATUS, Variables.IconPath or DEFAULT_ICON)
	end
end
function Core.OpenIconMenu()
	if awsmDropdown then
		awsmDropdown.Close()
		-- Wait a moment for dropdown to fully close before opening icon menu
		if Lib and Lib.Timer then
			Lib.Timer.Remove("ZZPSC_OpenIconMenuDelay")
			Lib.Timer.Add({0.1}, function()
				if ZZPSC_IconSelection then
					ZZPSC_OpenIconMenu()
				end
			end, "ZZPSC_OpenIconMenuDelay")
			return
		end
	end
	if ZZPSC_IconSelection then
		ZZPSC_OpenIconMenu()
	end
end

function Core.OpenDetailsMenu()
	local dropdown = Core.BuildTooltipDetailsDropdown()
	awsmDropdown.Open(dropdown)
end

function Core.BuildStatusDropdown()
	local totalCakes = GetBagItemCount and GetBagItemCount(FOOD_MILLER_CAKE_ID) or 0
	local cakeCountTemplate = Locale.Get("BUTTON_FEED_MILLER_COUNT")
	local cakeBaseCount = string.format(cakeCountTemplate, totalCakes)
	local cakeNumStr = tostring(totalCakes)
	local cakeColoredCount = cakeBaseCount:gsub(cakeNumStr, "|cffffffff"..cakeNumStr.."|cffffd700", 1)
	local cakeLine = "|cffffd700"..cakeColoredCount.."|r"
	local totalEggs = GetBagItemCount and GetBagItemCount(GOLD_EGG_ITEM_ID) or 0
	local eggCountTemplate = Locale.Get("BUTTON_GOLDEGG_COUNT")
	local eggBaseCount = string.format(eggCountTemplate, totalEggs)
	local eggNumStr = tostring(totalEggs)
	local eggColoredCount = eggBaseCount:gsub(eggNumStr, "|cffffffff"..eggNumStr.."|cffffd700", 1)
	local eggLine = "|cffffd700"..eggColoredCount.."|r"
	local totalPotions = GetBagItemCount and GetBagItemCount(POWER_POTION_ITEM_ID) or 0
	local potionCountTemplate = Locale.Get("BUTTON_POWERPOTION_COUNT")
	local potionBaseCount = string.format(potionCountTemplate, totalPotions)
	local potionNumStr = tostring(totalPotions)
	local potionColoredCount = potionBaseCount:gsub(potionNumStr, "|cffffffff"..potionNumStr.."|cffffd700", 1)
	local potionLine = "|cffffd700"..potionColoredCount.."|r"

	Variables.LastFeedCounts = Variables.LastFeedCounts or {}
	Variables.LastFeedCounts[FOOD_MILLER_CAKE_ID] = totalCakes
	Variables.LastFeedCounts[GOLD_EGG_ITEM_ID] = totalEggs
	Variables.LastFeedCounts[POWER_POTION_ITEM_ID] = totalPotions

	local autoExchangeEntry = {
		Title = Locale.Get("AUTO_EXCHANGE_LABEL"),
		Type = "CheckButton",
		Value = function()
			return ZZPetSummCheck_Config.AutoExchangeEnhancementPotions == true
		end,
		Callback = function(_, newValue)
			local enabled = newValue == true or newValue == 1
			ZZPetSummCheck_Config.AutoExchangeEnhancementPotions = enabled
			local autoExchange = Core.AutoExchange
			if autoExchange and autoExchange.SetEnabled then
				autoExchange.SetEnabled(enabled)
			end
			SaveVariablesPerCharacter("ZZPetSummCheck_Config")
		end,
		Tooltip = {
			"|cffffd700"..Locale.Get("AUTO_EXCHANGE_DESC").."|r",
		},
	}

	local entries = {}

	if ZZPetSummCheck_Config.ShowAutoExchangeToggle ~= false then
		table.insert(entries, autoExchangeEntry)
	end

	table.insert(entries, {
			Title = Locale.Get("BUTTON_GOLDEGG_TITLE"),
			Type = "Button",
			Icon = "Interface/Addons/ZZPetSummCheck/graphics/gold_egg_icon.png",
			Click = function()
				Core.FeedAllGoldEggs()
				awsmDropdown.Close()
			end,
			Tooltip = {
				eggLine,
				"|cffffd700"..Locale.Get("BUTTON_GOLDEGG_DESC").."|r",
				true,
				Locale.Get("BUTTON_GOLDEGG_HINT"),
			},
		})
	table.insert(entries, {
			Title = Locale.Get("BUTTON_POWERPOTION_TITLE"),
			Type = "Button",
			Icon = "Interface/Addons/ZZPetSummCheck/graphics/pet_growth_potion_icon.png",
			Click = function()
				Core.FeedAllPowerPotions()
				awsmDropdown.Close()
			end,
			Tooltip = {
				potionLine,
				"|cffffd700"..Locale.Get("BUTTON_POWERPOTION_DESC").."|r",
				true,
				Locale.Get("BUTTON_POWERPOTION_HINT"),
			},
		})
	table.insert(entries, {
			Title = Locale.Get("BUTTON_FEED_MILLER_TITLE"),
			Type = "Button",
			Icon = "Interface/Addons/ZZPetSummCheck/graphics/miller_cake_icon.png",
			Click = function()
				Core.FeedAllMillerCakes()
				awsmDropdown.Close()
			end,
			Tooltip = {
				cakeLine,
				"|cffffd700"..Locale.Get("BUTTON_FEED_MILLER_DESC").."|r",
				true,
				Locale.Get("TOOLTIP_ACTION_MILLER_TIP"),
			},
		})

	return entries
end

function Core.OpenStatusDropdown()
	ZZIB.Buttons.UpdateDropdown(BTN_PET_STATUS, Core.BuildStatusDropdown())
	ZZIB.Buttons.ToggleDropdown(BTN_PET_STATUS, true)
end

