------------------------------------------------------------
-- FEED WORKFLOW MODULE -------------------------------------
------------------------------------------------------------
local Plugin = ZZPetSummCheck
if not Plugin then
	return
end

local Locales = Plugin.Locales
local Variables = Plugin.Variables
local Core = Plugin.Core
local Feed = Core.Feed or {}
Core.Feed = Feed

local Lib = ZZLibrary
local Locale = Plugin.Locale

local suppressionPath = Plugin.System.Path.."/core_suppression.lua"
local Suppression = Core.Suppression
if not Suppression then
	local ok, result = pcall(dofile, suppressionPath)
	if ok then
		Suppression = result
		Core.Suppression = result
	else
		Suppression = Core.Suppression or {}
	end
end

local Configs = Feed.Configs or Plugin.FeedConfigs or {}
Feed.Configs = Configs

local Constants = Plugin.Constants or {}
local BAG_SLOT_MAX = Constants.BAG_SLOT_MAX or 180
local PET_TRAINING_MAX = Constants.PET_TRAINING_MAX or 10000

local string = string
local tonumber = tonumber
local math = math

local MILLER_FEED_BATCH = 10
local MILLER_FEED_TICK = 0.05
local FEED_ADJUST_TIMER_KEY = "ZZPSC_FeedAdjust"
local MILLER_FEED_TIMER_KEY = "ZZPSC_MillerFeedTimer"
local MILLER_FEED_SUPPRESS_KEY = "ZZPSC_MillerSuppress"
local MILLER_FEED_SUPPRESS_DURATION = 3

local PendingFeed = nil
local ActiveFeedSession = nil

local TEXT_PET_FEED_SUCCESS = TEXT("SYS_PET_FEED_SUCCEED")
local TEXT_PET_FEED_FAILED = TEXT("SYS_PET_FEED_FAILED")
local TEXT_PET_FULL_WARNING = TEXT("SYS_GAMEMSGEVENT_900")
local TEXT_PET_ITEM_FULL = TEXT("PET_ITEM_FULL")

local function LocaleGet(key)
	if Locale and Locale.Get then
		return Locale.Get(key)
	end
	if Locales then
		return Locales[key] or key
	end
	return key
end

local function UpdateActiveSession(session)
	ActiveFeedSession = session
	Feed.ActiveSession = session
end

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

local function GetTooltipCountForConfig(config)
	if not config or not config.itemId then
		return 0
	end
	local counts = Variables.LastFeedCounts
	if not counts then
		return 0
	end
	return counts[config.itemId] or 0
end

local function AdjustSuppressionWindow(job)
	if PendingFeed ~= job then
		return
	end
	local nowTime = type(GetTime) == "function" and GetTime() or 0
	local startTime = job.startTime or nowTime
	local elapsed = nowTime - startTime
	local fedTotal = job.fedTotal or 0
	if elapsed <= 0 or fedTotal <= 0 then
		job.suppressUntil = math.max(job.suppressUntil or 0, nowTime + MILLER_FEED_SUPPRESS_DURATION)
		return
	end
	local remainingItems = job.remaining or 0
	if remainingItems <= 0 then
		return
	end
	local feedRate = fedTotal / elapsed
	if feedRate <= 0 then
		job.suppressUntil = math.max(job.suppressUntil or 0, nowTime + MILLER_FEED_SUPPRESS_DURATION)
		return
	end
	local remainingTime = remainingItems / feedRate
	local projected = remainingTime * 1.5
	local newDeadline = nowTime + projected
	job.suppressUntil = math.max(job.suppressUntil or 0, newDeadline)
	if Suppression.ManualExtend then
		Suppression.ManualExtend(job.suppressUntil or nowTime)
	end
end

local function ScheduleSuppressionAdjustment(job)
	local nowTime = type(GetTime) == "function" and GetTime() or 0
	job.startTime = nowTime
	job.suppressUntil = math.max(job.suppressUntil or 0, nowTime + MILLER_FEED_SUPPRESS_DURATION)
	if Suppression.ManualExtend then
		Suppression.ManualExtend(job.suppressUntil or nowTime)
	end
	Lib.Timer.Remove(FEED_ADJUST_TIMER_KEY)
	Lib.Timer.Add({2}, function()
		AdjustSuppressionWindow(job)
	end, FEED_ADJUST_TIMER_KEY)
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
		if Suppression.ManualExtend then
			Suppression.ManualExtend(feedData.suppressUntil)
		end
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
			Feed.Start(config)
			return
		end

		local sessionTotal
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
		local summaryText = string.format(LocaleGet(summaryKey), totalFed)
		local now = type(GetTime) == "function" and GetTime() or 0
		if Suppression.ManualExtend then
			local now = type(GetTime) == "function" and GetTime() or 0
			Suppression.ManualExtend(now + 1)
		end
		Lib.Timer.Remove(MILLER_FEED_SUPPRESS_KEY)
		Lib.Timer.Add({1}, function()
			if DEFAULT_CHAT_FRAME then
				DEFAULT_CHAT_FRAME:AddMessage("|cffffd700"..summaryText.."|r")
			end
			if Suppression.Disable then
				Suppression.Disable()
			end
		end, MILLER_FEED_SUPPRESS_KEY)
		UpdateActiveSession(nil)
	end
end

local function BeginFeed(job)
	PendingFeed = job
	if not job.isContinuation then
		if DEFAULT_CHAT_FRAME and Locale and Locale.Get then
			DEFAULT_CHAT_FRAME:AddMessage("|cffffd700"..Locale.Get("START_FEEDING_MESSAGE").."|r")
		end
	end
	if Suppression.SetMatchers then
		Suppression.SetMatchers({
			TEXT_PET_FEED_SUCCESS,
			TEXT_PET_FEED_FAILED,
			TEXT_PET_ITEM_FULL,
		}, {
			TEXT_PET_FULL_WARNING,
			TEXT_PET_ITEM_FULL,
		})
	end
	if Suppression.Enable then
		Suppression.Enable(MILLER_FEED_SUPPRESS_DURATION, MILLER_FEED_SUPPRESS_KEY)
	end
	ScheduleSuppressionAdjustment(job)
	Feed.Execute(job)
end

local function StartFeedJob(config)
	if not config then
		return
	end

	local slot = Variables.SelectedSlot or 1
	if not GetPetItemName or not GetPetItemName(slot) then
		return
	end

	local tooltipCount = GetTooltipCountForConfig(config)
	local totalCount = GetBagItemCount and GetBagItemCount(config.itemId) or 0
	if totalCount <= 0 then
		if tooltipCount > 0 then
			totalCount = tooltipCount
		elseif DEFAULT_CHAT_FRAME then
			DEFAULT_CHAT_FRAME:AddMessage(TEXT("SYS_ITEM_NOT_FIND"))
		end
		if totalCount <= 0 then
			return
		end
	end

	local trainingPerItem = config.trainingPerItem or 0
	local currentTraining = GetPetItemAbility and GetPetItemAbility(slot, "UNDERGO") or 0
	local projectedTraining = currentTraining + (totalCount * trainingPerItem)
	local now = type(GetTime) == "function" and GetTime() or 0
	local feedItemName = ResolveFeedItemName(config, config.feedItemName or config.itemName)

	local isContinuation = ActiveFeedSession
		and ActiveFeedSession.itemId == config.itemId
		and ActiveFeedSession.inProgress
	local isPetSummonedNow = type(IsPetSummoned) == "function" and IsPetSummoned(slot)

	if not isContinuation then
		UpdateActiveSession({
			itemId = config.itemId,
			total = totalCount,
			inProgress = true,
			summaryLocale = config.summaryLocale or "MILLER_FEED_SUMMARY",
			ignoreCapWarning = ZZPetSummCheck_Config.SkipCapWarning == true,
			petWasSummoned = isPetSummonedNow,
		})
	else
		ActiveFeedSession.summaryLocale = config.summaryLocale or ActiveFeedSession.summaryLocale
		if not ActiveFeedSession.total then
			ActiveFeedSession.total = totalCount
		end
		ActiveFeedSession.inProgress = true
		if ZZPetSummCheck_Config.SkipCapWarning == true then
			ActiveFeedSession.ignoreCapWarning = true
		end
	end

	local sessionTotal = ActiveFeedSession and ActiveFeedSession.total or totalCount
	local petWasSummoned = ActiveFeedSession and ActiveFeedSession.petWasSummoned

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
		isContinuation = isContinuation,
	}

	Lib.Timer.Remove(FEED_ADJUST_TIMER_KEY)

	local skipCapWarning = ZZPetSummCheck_Config.SkipCapWarning == true
	if ActiveFeedSession and ActiveFeedSession.ignoreCapWarning then
		skipCapWarning = true
	end

	if projectedTraining > PET_TRAINING_MAX then
		if skipCapWarning then
			ActiveFeedSession.ignoreCapWarning = true
		else
			Lib.Timer.Remove(MILLER_FEED_TIMER_KEY)
			job.capOverflow = projectedTraining - PET_TRAINING_MAX
			job.warningLocale = config.warningLocale
			PendingFeed = job
			local warningKey = config.warningLocale or "BUTTON_FEED_MILLER_WARNING"
			if StaticPopupDialogs["ZZPETSUMMCHECK_FEED_CONFIRM"] then
				local warningText = string.format(LocaleGet(warningKey), totalCount, job.capOverflow or 0)
				local footnote = LocaleGet("CAP_WARNING_FOOTNOTE")
				StaticPopupDialogs["ZZPETSUMMCHECK_FEED_CONFIRM"].text = warningText .. "\n\n" .. footnote
			end
			StaticPopup_Show("ZZPETSUMMCHECK_FEED_CONFIRM")
			return
		end
	end

	if petWasSummoned then
		if FeedItemToPet and FeedItemToPet(slot, feedItemName or "") then
			Core.UpdatePet()
		end
		ActiveFeedSession.inProgress = false
		ActiveFeedSession = nil
		PendingFeed = nil
		return
	end

	BeginFeed(job)
end

function Feed.Start(config)
	StartFeedJob(config)
end

function Feed.Execute(data)
	if not data or not data.remaining or data.remaining <= 0 then
		return
	end

	PendingFeed = data
	PendingFeed.fedAny = data.fedAny or false
	PendingFeed.fedTotal = data.fedTotal or 0

	Lib.Timer.Remove(MILLER_FEED_TIMER_KEY)
	Lib.Timer.Add({0, MILLER_FEED_TICK}, ProcessFeedJob, MILLER_FEED_TIMER_KEY)
end

Core.ExecuteFeedJob = Feed.Execute

function Core.FeedAllMillerCakes()
	Feed.Start(Configs.Miller)
end

function Core.FeedAllGoldEggs()
	Feed.Start(Configs.GoldEgg)
end

function Core.FeedAllPowerPotions()
	Feed.Start(Configs.PowerPotion)
end

StaticPopupDialogs = StaticPopupDialogs or {}
StaticPopupDialogs["ZZPETSUMMCHECK_FEED_CONFIRM"] = {
	text = "",
	button1 = TEXT("YES"),
	button2 = TEXT("NO"),
	OnAccept = function()
		if PendingFeed then
			if ActiveFeedSession then
				ActiveFeedSession.ignoreCapWarning = true
			end
			BeginFeed(PendingFeed)
		end
	end,
	OnCancel = function()
		if Suppression.Disable then
			Suppression.Disable()
		end
		Lib.Timer.Remove(MILLER_FEED_TIMER_KEY)
		Lib.Timer.Remove(FEED_ADJUST_TIMER_KEY)
		PendingFeed = nil
		UpdateActiveSession(nil)
	end,
	timeout = 0,
	whileDead = 1,
	exclusive = 1,
	showAlert = 1,
	hideOnEscape = 1,
}

return Feed

