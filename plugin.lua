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
SaveVariables("ZZPetSummCheck_Config")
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

ZZPetSummCheck = {
	System = {
		Name = "ZZPetSummCheck",
		Path = ROOT,
		Icon = ROOT.."/graphics/default_icon.png",
		Version = VERSION,
		Author = "Cursor Assistant",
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
local MILLER_FEED_BATCH = 10
local MILLER_FEED_TICK = 0.05
local FEED_ADJUST_TIMER_KEY = "ZZPSC_FeedAdjust"
local MILLER_FEED_TIMER_KEY = "ZZPSC_MillerFeedTimer"
local MILLER_FEED_SUPPRESS_KEY = "ZZPSC_MillerSuppress"
local MILLER_FEED_SUPPRESS_DURATION = 3
local PendingFeed = nil
local ActiveFeedSession = nil
local ChatSuppressedUntil = 0
local OriginalChatAddMessage
local OriginalWarningAddMessage
local TEXT_PET_FEED_SUCCESS = TEXT("SYS_PET_FEED_SUCCEED")
local TEXT_PET_FEED_FAILED = TEXT("SYS_PET_FEED_FAILED")
local TEXT_PET_FULL_WARNING = TEXT("SYS_GAMEMSGEVENT_900")
local TEXT_PET_ITEM_FULL = TEXT("PET_ITEM_FULL")
local function IsSuppressionActive()
	return ChatSuppressedUntil ~= 0 and type(GetTime) == "function" and GetTime() < ChatSuppressedUntil
end

local function ClearMessageSuppression()
	Lib.Timer.Remove(MILLER_FEED_SUPPRESS_KEY)
	if OriginalChatAddMessage then
		DEFAULT_CHAT_FRAME.AddMessage = OriginalChatAddMessage
		OriginalChatAddMessage = nil
	end
	if OriginalWarningAddMessage then
		WarningFrame.AddMessage = OriginalWarningAddMessage
		OriginalWarningAddMessage = nil
	end
	ChatSuppressedUntil = 0
end

local function SuppressChatMessages(frame, message, ...)
	if IsSuppressionActive() and type(message) == "string" then
		if (TEXT_PET_FEED_SUCCESS and string.find(message, TEXT_PET_FEED_SUCCESS, 1, true))
			or (TEXT_PET_FEED_FAILED and string.find(message, TEXT_PET_FEED_FAILED, 1, true))
			or (TEXT_PET_ITEM_FULL and string.find(message, TEXT_PET_ITEM_FULL, 1, true)) then
			return
		end
	end
	if OriginalChatAddMessage then
		return OriginalChatAddMessage(frame, message, ...)
	end
end

local function SuppressWarningMessages(frame, message, ...)
	if IsSuppressionActive() and type(message) == "string" then
		if (TEXT_PET_FULL_WARNING and string.find(message, TEXT_PET_FULL_WARNING, 1, true))
			or (TEXT_PET_ITEM_FULL and string.find(message, TEXT_PET_ITEM_FULL, 1, true)) then
			return
		end
	end
	if OriginalWarningAddMessage then
		return OriginalWarningAddMessage(frame, message, ...)
	end
end

local function EnableMessageSuppression()
	if not OriginalChatAddMessage then
		OriginalChatAddMessage = DEFAULT_CHAT_FRAME.AddMessage
		DEFAULT_CHAT_FRAME.AddMessage = SuppressChatMessages
	end
	if not OriginalWarningAddMessage then
		OriginalWarningAddMessage = WarningFrame.AddMessage
		WarningFrame.AddMessage = SuppressWarningMessages
	end
	local now = type(GetTime) == "function" and GetTime() or 0
	ChatSuppressedUntil = math.max(ChatSuppressedUntil or 0, now + MILLER_FEED_SUPPRESS_DURATION)
	Lib.Timer.Remove(MILLER_FEED_SUPPRESS_KEY)
	Lib.Timer.Add({MILLER_FEED_SUPPRESS_DURATION}, function()
		local current = type(GetTime) == "function" and GetTime() or 0
		if current >= ChatSuppressedUntil then
			ClearMessageSuppression()
		end
	end, MILLER_FEED_SUPPRESS_KEY)
end

local function DisableMessageSuppression()
	ChatSuppressedUntil = 0
	ClearMessageSuppression()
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

local function ResolveFeedItemName(config, defaultName)
	if defaultName and defaultName ~= "" then
		return defaultName
	end
	if not config.itemId or not GetBagItemInfo then
		return defaultName
	end
	for bagSlot = 1, BAG_SLOT_MAX do
		local _, _, name = GetBagItemInfo(bagSlot)
		if name and name ~= "" then
			if GetBagItemLink then
				local link = GetBagItemLink(bagSlot)
				if link then
					local id = tonumber(string.match(link, "Hitem:(%d+):"))
					if id == config.itemId then
						return name
					end
				end
			end
		end
	end
	return defaultName
end

local function StartFeedJob(config)
	local slot = Variables.SelectedSlot or 1
	if not GetPetItemName or not GetPetItemName(slot) then
		return
	end

	local totalCount = GetBagItemCount and GetBagItemCount(config.itemId) or 0
	if totalCount <= 0 then
		if DEFAULT_CHAT_FRAME then
			DEFAULT_CHAT_FRAME:AddMessage(TEXT("SYS_ITEM_NOT_FIND"))
		end
		return
	end

	local trainingPerItem = config.trainingPerItem or 0
	local currentTraining = GetPetItemAbility and GetPetItemAbility(slot, "UNDERGO") or 0
	local projectedTraining = currentTraining + (totalCount * trainingPerItem)
	local now = type(GetTime) == "function" and GetTime() or 0
	local feedItemName = ResolveFeedItemName(config, config.feedItemName or config.itemName)

	local isContinuation = ActiveFeedSession
		and ActiveFeedSession.itemId == config.itemId
		and ActiveFeedSession.inProgress

	if not isContinuation then
		ActiveFeedSession = {
			itemId = config.itemId,
			total = totalCount,
			inProgress = true,
			summaryLocale = config.summaryLocale or "MILLER_FEED_SUMMARY",
		}
	else
		ActiveFeedSession.summaryLocale = config.summaryLocale or ActiveFeedSession.summaryLocale
		if not ActiveFeedSession.total then
			ActiveFeedSession.total = totalCount
		end
		ActiveFeedSession.inProgress = true
	end

	local sessionTotal = ActiveFeedSession and ActiveFeedSession.total or totalCount

	local job = {
		slot = slot,
		total = totalCount,
		remaining = totalCount,
		fedAny = false,
		fedTotal = 0,
		feedItemName = feedItemName or "",
		summaryLocale = config.summaryLocale or "MILLER_FEED_SUMMARY",
		trainingPerItem = trainingPerItem,
		suppressUntil = now + MILLER_FEED_SUPPRESS_DURATION,
		config = config,
		initialCount = totalCount,
		sessionTotal = sessionTotal,
		sessionItemId = config.itemId,
	}

	Lib.Timer.Remove(FEED_ADJUST_TIMER_KEY)

	if projectedTraining > PET_TRAINING_MAX then
		Lib.Timer.Remove(MILLER_FEED_TIMER_KEY)
		job.capOverflow = projectedTraining - PET_TRAINING_MAX
		job.warningLocale = config.warningLocale
		PendingFeed = job
		local warningKey = config.warningLocale or "BUTTON_FEED_MILLER_WARNING"
		if StaticPopupDialogs["ZZPETSUMMCHECK_FEED_CONFIRM"] then
			StaticPopupDialogs["ZZPETSUMMCHECK_FEED_CONFIRM"].text = string.format(Locale.Get(warningKey), totalCount, job.capOverflow or 0)
		end
		StaticPopup_Show("ZZPETSUMMCHECK_FEED_CONFIRM")
		return
	end

	PendingFeed = job
	EnableMessageSuppression()
	ScheduleSuppressionAdjustment(job)
	Core.ExecuteFeedJob(job)
end

AdjustSuppressionWindow = function(job)
	if PendingFeed ~= job then
		return
	end
	local nowTime = type(GetTime) == "function" and GetTime() or 0
	local startTime = job.startTime or nowTime
	local elapsed = nowTime - startTime
	local fedTotal = job.fedTotal or 0
	if elapsed <= 0 or fedTotal <= 0 then
		job.suppressUntil = math.max(job.suppressUntil or 0, nowTime + MILLER_FEED_SUPPRESS_DURATION)
		ChatSuppressedUntil = math.max(ChatSuppressedUntil or 0, job.suppressUntil or nowTime)
		return
	end
	local remainingItems = job.remaining or 0
	if remainingItems <= 0 then
		return
	end
	local feedRate = fedTotal / elapsed
	if feedRate <= 0 then
		job.suppressUntil = math.max(job.suppressUntil or 0, nowTime + MILLER_FEED_SUPPRESS_DURATION)
		ChatSuppressedUntil = math.max(ChatSuppressedUntil or 0, job.suppressUntil or nowTime)
		return
	end
	local remainingTime = remainingItems / feedRate
	local projected = remainingTime * 1.5
	local newDeadline = nowTime + projected
	job.suppressUntil = math.max(job.suppressUntil or 0, newDeadline)
	ChatSuppressedUntil = math.max(ChatSuppressedUntil or 0, job.suppressUntil or nowTime)
end

ScheduleSuppressionAdjustment = function(job)
	local nowTime = type(GetTime) == "function" and GetTime() or 0
	job.startTime = nowTime
	job.suppressUntil = math.max(job.suppressUntil or 0, nowTime + MILLER_FEED_SUPPRESS_DURATION)
	ChatSuppressedUntil = math.max(ChatSuppressedUntil or 0, job.suppressUntil or nowTime)
	Lib.Timer.Remove(FEED_ADJUST_TIMER_KEY)
	Lib.Timer.Add({2}, function()
		AdjustSuppressionWindow(job)
	end, FEED_ADJUST_TIMER_KEY)
end

function Locale.Get(key)
	return Plugin.Locales[key] or key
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

local function FeedPetUsingItem(slot, itemName, count)
	if not count or count <= 0 then
		return true
	end

	local total = 0
	for bagSlot = 1, BAG_SLOT_MAX do
		local foundSlot, _, name = GetBagItemInfo(bagSlot)
		if name == itemName then
			local stackCount = GetBagItemCount(foundSlot) or 0
			total = total + stackCount

			PickupBagItem(foundSlot)
			ClickPetFeedItem()
			while GetBagItemCount(foundSlot) and GetBagItemCount(foundSlot) > 0 and count > 0 do
				FeedPet(slot)
				count = count - 1
			end
			ClearPetFeedItem()

			if count <= 0 then
				return true
			end
		end
	end

	if total <= 0 then
		return false
	end
	return count <= 0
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
	ZZIB.Tools.Config.Check("ZZPetSummCheck_Config", Settings)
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
		SaveVariables("ZZPetSummCheck_Config")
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
			local nextLevelExp = LevelExp and LevelExp[(Variables.PetLevel or 0) + 1] or 0
			local currentExp = Variables.PetExperience or 0
			local expPercent = nextLevelExp > 0 and (currentExp / nextLevelExp * 100) or 0
			local experienceLine = string.format("%d / %d (%.2f%%)", currentExp, nextLevelExp, expPercent)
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
		}
		if #content > 0 then
			table.insert(tooltip.Content, true)
		end
		table.insert(tooltip.Content, feedHint)
		table.insert(tooltip.Content, {Locale.Get("TOOLTIP_ACTION_FEED_REQUIREMENT"), FOOD_LOYALTY_NAME..", "..FOOD_HUNGER_NAME})
		ZZIB.Buttons.UpdateTooltip(BTN_PET_STATUS, tooltip)
	else
		local tooltip = {
			Title = Locale.Get("TOOLTIP_TITLE"),
			Content = {
				{"|cffffd700"..Locale.Get("TOOLTIP_PET_SLOT").."|r", "|cffffffff"..string.format(Locale.Get("TOOLTIP_SLOT_VALUE"), slot).."|r"},
				"|cffff0000"..Locale.Get("TOOLTIP_NO_PET").."|r",
			},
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
	if ZZPSC_IconSelection then
		ZZPSC_OpenIconMenu()
	end
end

function Core.OpenDetailsMenu()
	local dropdown = Core.BuildTooltipDetailsDropdown()
	awsmDropdown.Open(dropdown)
end

local function FeedItemToPet(slot, itemName)
	local foodName = itemName
	local foodCount = GetPetFeedItem(-1) or 0

	for i = 1, foodCount do
		SetPetFeedItem(i)
		if GetPetFeedFoodItem() == foodName then
			FeedPet(slot)
			ClearPetFeedItem()
			return true
		end
	end

	ClearPetFeedItem()
	return false
end

local function ProcessFeedJob()
	local feedData = PendingFeed
	if not feedData then
		Lib.Timer.Remove(MILLER_FEED_TIMER_KEY)
		return
	end

	if feedData.suppressUntil then
		ChatSuppressedUntil = math.max(ChatSuppressedUntil or 0, feedData.suppressUntil)
	end

	local processed = 0
	while processed < MILLER_FEED_BATCH and feedData.remaining > 0 do
		if not FeedItemToPet(feedData.slot, feedData.feedItemName) then
			feedData.remaining = 0
			break
		end
		feedData.fedAny = true
		feedData.fedTotal = (feedData.fedTotal or 0) + 1
		feedData.remaining = feedData.remaining - 1
		processed = processed + 1
	end

	Core.UpdatePet()

	if feedData.remaining <= 0 then
		local config = feedData.config
		local leftover = 0
		if config and config.itemId and GetBagItemCount then
			leftover = GetBagItemCount(config.itemId) or 0
		end
		if leftover > 0 and feedData.fedAny and config then
			PendingFeed = nil
			Lib.Timer.Remove(MILLER_FEED_TIMER_KEY)
			Lib.Timer.Remove(FEED_ADJUST_TIMER_KEY)
			if feedData.slot then
				Variables.SelectedSlot = feedData.slot
			end
			StartFeedJob(config)
			return
		end

		local sessionTotal = nil
		if ActiveFeedSession and feedData.sessionItemId and ActiveFeedSession.itemId == feedData.sessionItemId then
			sessionTotal = ActiveFeedSession.total
			ActiveFeedSession.inProgress = false
		elseif feedData.sessionTotal then
			sessionTotal = feedData.sessionTotal
		end
		local totalFed = sessionTotal or feedData.initialCount or feedData.fedTotal or 0
		PendingFeed = nil
		Lib.Timer.Remove(MILLER_FEED_TIMER_KEY)
		Lib.Timer.Remove(FEED_ADJUST_TIMER_KEY)
		local summaryKey = feedData.summaryLocale or "MILLER_FEED_SUMMARY"
		local summaryText = string.format(Locale.Get(summaryKey), totalFed)
		local now = type(GetTime) == "function" and GetTime() or 0
		ChatSuppressedUntil = math.max(ChatSuppressedUntil or 0, now + 1)
		Lib.Timer.Remove(MILLER_FEED_SUPPRESS_KEY)
		Lib.Timer.Add({1}, function()
			if DEFAULT_CHAT_FRAME then
				DEFAULT_CHAT_FRAME:AddMessage("|cffffd700"..summaryText.."|r")
			end
			DisableMessageSuppression()
		end, MILLER_FEED_SUPPRESS_KEY)
		ActiveFeedSession = nil
	end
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
	return {
		{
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
		},
		{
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
		},
		{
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
		},
	}
end

function Core.OpenStatusDropdown()
	ZZIB.Buttons.UpdateDropdown(BTN_PET_STATUS, Core.BuildStatusDropdown())
	ZZIB.Buttons.ToggleDropdown(BTN_PET_STATUS, true)
end

function Core.FeedAllMillerCakes()
	StartFeedJob(FEED_CONFIGS.Miller)
end

function Core.FeedAllGoldEggs()
	StartFeedJob(FEED_CONFIGS.GoldEgg)
end

function Core.FeedAllPowerPotions()
	StartFeedJob(FEED_CONFIGS.PowerPotion)
end

function Core.ExecuteFeedJob(data)
	if not data or not data.remaining or data.remaining <= 0 then
		return
	end

	PendingFeed = data
	PendingFeed.fedAny = data.fedAny or false
	PendingFeed.fedTotal = data.fedTotal or 0

	Lib.Timer.Remove(MILLER_FEED_TIMER_KEY)
	Lib.Timer.Add({0, MILLER_FEED_TICK}, ProcessFeedJob, MILLER_FEED_TIMER_KEY)
end

StaticPopupDialogs = StaticPopupDialogs or {}
StaticPopupDialogs["ZZPETSUMMCHECK_FEED_CONFIRM"] = {
	text = "",
	button1 = TEXT("YES"),
	button2 = TEXT("NO"),
	OnAccept = function()
		if PendingFeed then
			EnableMessageSuppression()
			ScheduleSuppressionAdjustment(PendingFeed)
			Core.ExecuteFeedJob(PendingFeed)
		end
	end,
	OnCancel = function()
		DisableMessageSuppression()
		Lib.Timer.Remove(MILLER_FEED_TIMER_KEY)
		Lib.Timer.Remove(FEED_ADJUST_TIMER_KEY)
		PendingFeed = nil
		ActiveFeedSession = nil
	end,
	timeout = 0,
	whileDead = 1,
	exclusive = 1,
	showAlert = 1,
	hideOnEscape = 1,
}

local IconMenu = {
	Page = 0,
	ButtonsPerPage = 56,
	Arranged = false,
}
local function IconMenuStartIndex()
	return IconMenu.Page * IconMenu.ButtonsPerPage
end
local function IconMenuArrange()
	if IconMenu.Arranged then
		return
	end
	local anchorParent = _G["ZZPSC_IconGrid"]
	if not anchorParent then
		return
	end
	for i = 1, IconMenu.ButtonsPerPage do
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
	IconMenu.Arranged = true
end
local function IconMenuUpdatePageLabel()
	local label = _G["ZZPSC_PageLabel"]
	if not label then return end
	local totalPages = #ICONS > 0 and math.ceil(#ICONS / IconMenu.ButtonsPerPage) or 1
	if totalPages < 1 then totalPages = 1 end
	label:SetText(string.format("(%d/%d)", IconMenu.Page + 1, totalPages))
end
local function IconMenuUpdate()
	IconMenuArrange()
	for i = 1, IconMenu.ButtonsPerPage do
		local button = _G["ZZPSC_Icon"..i]
		if button then
			local texture = _G["ZZPSC_Icon"..i.."Icon"]
			local index = IconMenuStartIndex() + i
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
	IconMenuUpdatePageLabel()
end
local function IconMenuShow()
	IconMenu.Page = 0
	IconMenu.Arranged = false
	IconMenuUpdate()
	if ZZPSC_IconSelection then
		ZZPSC_IconSelection:Show()
	end
end
local function IconMenuSelect(button)
	if not button then return end
	local id = button:GetID()
	local index = IconMenuStartIndex() + id
	local iconKey = ICONS[index]
	if not iconKey then return end
	local path = string.format("Interface/%s.png", iconKey)
	ApplyFn.IconPath(nil, path)
	IconMenuUpdate()
end
local function IconMenuNextPage()
	if (IconMenu.Page + 1) * IconMenu.ButtonsPerPage < #ICONS then
		IconMenu.Page = IconMenu.Page + 1
		IconMenuUpdate()
	end
end
local function IconMenuPrevPage()
	if IconMenu.Page > 0 then
		IconMenu.Page = IconMenu.Page - 1
		IconMenuUpdate()
	end
end

function ZZPSC_OpenIconMenu()
	IconMenuShow()
end
function ZZPSC_SelectIcon(this)
	IconMenuSelect(this)
end
function ZZPSC_SwapPageFwd()
	IconMenuNextPage()
end
function ZZPSC_SwapPageBwd()
	IconMenuPrevPage()
end

