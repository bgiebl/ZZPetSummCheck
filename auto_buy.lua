------------------------------------------------------------
-- AUTO BUY PET FOOD MODULE ---------------------------------
------------------------------------------------------------
local Plugin = ZZPetSummCheck
if not Plugin then
	return
end

local Lib = ZZLibrary
local Core = Plugin.Core
local System = Plugin.System or {}
local Locale = Plugin.Locale or {}

Core.AutoBuyPetFood = Core.AutoBuyPetFood or {}
local AutoBuyPetFood = Core.AutoBuyPetFood
AutoBuyPetFood.enabled = AutoBuyPetFood.enabled or false
AutoBuyPetFood.eventsRegistered = AutoBuyPetFood.eventsRegistered or false

local Constants = Plugin.Constants or {}
local FOOD_LOYALTY_ID = Constants.FOOD_LOYALTY_ITEM_ID or 204510
local FOOD_HUNGER_ID = Constants.FOOD_HUNGER_ITEM_ID or 204925
local FOOD_MILLER_CAKE_ID = Constants.FOOD_MILLER_CAKE_ID or 204791
local GOLD_EGG_ITEM_ID = Constants.GOLD_EGG_ITEM_ID or 204792

local AUTO_BUY_DESIRED_STACK = 99
local AUTO_BUY_TIMER_KEY = "ZZPSC_AutoBuyPetFoodTimer"
local AUTO_BUY_RETRY_MAX = 3

local string_sub = string.sub
local string_match = string.match
local tonumber = tonumber
local pairs = pairs
local ipairs = ipairs
local table_insert = table.insert
local table_concat = table.concat
local math_floor = math.floor
local math_min = math.min

local LocaleGet = Locale.Get or function(key)
	local locales = Plugin.Locales or {}
	return locales[key] or key
end

local EVENT_KEYS = {
	STORE_OPEN = "ZZPetSummCheck_AutoBuy_StoreOpen",
	STORE_CLOSE = "ZZPetSummCheck_AutoBuy_StoreClose",
	STORE_ITEMS = "ZZPetSummCheck_AutoBuy_StoreItems",
}

local function AutoBuy_ShouldRun()
	return AutoBuyPetFood.enabled == true
end

local function AutoBuy_GetItemIdFromLink(link)
	if not link or link == "" then
		return nil
	end

	if ParseHyperlink then
		local ok, _, data = pcall(ParseHyperlink, link)
		if ok and data and type(data) == "string" and data ~= "" then
			local id = tonumber(string_sub(data, 1, 5), 16)
			if id then
				return id
			end
		end
	end

	local hexId = string_match(link, "Hitem:(%x+):")
	if hexId then
		local id = tonumber(hexId, 16)
		if id then
			return id
		end
	end

	local decimalId = string_match(link, "Hitem:(%d+):")
	if decimalId then
		return tonumber(decimalId)
	end

	return nil
end

local function AutoBuy_IsPetStore()
	if type(MillerFeed_IsStoreFromPetHunter) == "function" then
		local ok, result = pcall(MillerFeed_IsStoreFromPetHunter)
		if ok then
			return result == true
		end
	end

	local ok, sellsPetItems = pcall(function()
		local total = GetStoreSellItems and GetStoreSellItems()
		if not total or total <= 0 then
			return false
		end
		for i = 1, total do
			local link = GetStoreSellItemLink(i)
			if link and link ~= "" then
				local itemId = AutoBuy_GetItemIdFromLink(link)
				if itemId and (itemId == FOOD_MILLER_CAKE_ID or itemId == GOLD_EGG_ITEM_ID or itemId == FOOD_LOYALTY_ID or itemId == FOOD_HUNGER_ID) then
					return true
				end
			end
		end
		return false
	end)

	return ok and sellsPetItems or false
end

local function AutoBuy_Reset()
	Lib.Timer.Remove(AUTO_BUY_TIMER_KEY)
	AutoBuyPetFood.pending = false
	AutoBuyPetFood.retryCount = 0
	AutoBuyPetFood.hasRunForCurrentStore = false
end

local function AutoBuy_SafeStoreBuy(index, amount)
	if not StoreBuyItem or not amount or amount <= 0 then
		return false
	end
	local ok = pcall(StoreBuyItem, index, amount)
	return ok and true or false
end

local AutoBuy_TryPurchase

local function AutoBuy_Schedule(resetRetries)
	if not AutoBuy_ShouldRun() then
		return
	end
	if AutoBuyPetFood.hasRunForCurrentStore then
		return
	end
	if resetRetries then
		AutoBuyPetFood.retryCount = 0
	end
	if AutoBuyPetFood.pending then
		return
	end

	AutoBuyPetFood.pending = true
	Lib.Timer.Remove(AUTO_BUY_TIMER_KEY)
	Lib.Timer.Add({0.1}, function()
		AutoBuyPetFood.pending = false
		AutoBuy_TryPurchase()
	end, AUTO_BUY_TIMER_KEY)
end

local AUTO_BUY_ITEMS = {
	[FOOD_HUNGER_ID] = { desired = AUTO_BUY_DESIRED_STACK, name = TEXT("Sys204925_name") },
	[FOOD_LOYALTY_ID] = { desired = AUTO_BUY_DESIRED_STACK, name = TEXT("Sys204510_name") },
}
AutoBuyPetFood.Items = AUTO_BUY_ITEMS

AutoBuy_TryPurchase = function()
	if not AutoBuy_ShouldRun() then
		return
	end
	if AutoBuyPetFood.hasRunForCurrentStore then
		return
	end
	if not StoreFrame or not StoreFrame:IsVisible() then
		local retries = AutoBuyPetFood.retryCount or 0
		if retries < AUTO_BUY_RETRY_MAX then
			AutoBuyPetFood.retryCount = retries + 1
			AutoBuy_Schedule(false)
		end
		return
	end
	AutoBuyPetFood.retryCount = 0

	if not AutoBuy_IsPetStore() then
		AutoBuyPetFood.hasRunForCurrentStore = true
		return
	end

	local ok, numItems = pcall(GetStoreSellItems)
	if not ok then
		return
	end
	if not numItems or numItems <= 0 then
		local retries = AutoBuyPetFood.retryCount or 0
		if retries < AUTO_BUY_RETRY_MAX then
			AutoBuyPetFood.retryCount = retries + 1
			AutoBuy_Schedule(false)
		end
		return
	end

	AutoBuyPetFood.retryCount = 0
	AutoBuyPetFood.hasRunForCurrentStore = true

	local storeLookup = {}
	for i = 1, numItems do
		local link = GetStoreSellItemLink and GetStoreSellItemLink(i)
		if link and link ~= "" then
			local itemId = AutoBuy_GetItemIdFromLink(link)
			if itemId and AUTO_BUY_ITEMS[itemId] then
				local _, name, price, moneyType, _, stock, maxHeap, secondPrice, secondMoneyType = GetStoreSellItemInfo(i)
				storeLookup[itemId] = {
					index = i,
					name = name,
					price = price or 0,
					moneyType = moneyType,
					stock = stock,
					maxHeap = maxHeap,
					secondPrice = secondPrice,
					secondMoneyType = secondMoneyType,
				}
			end
		end
	end

	local purchased = {}
	local warnings = {}

	for itemId, itemInfo in pairs(AUTO_BUY_ITEMS) do
		local desired = itemInfo.desired or AUTO_BUY_DESIRED_STACK
		local currentCount = GetBagItemCount and GetBagItemCount(itemId) or 0
		local missing = desired - currentCount

		if missing > 0 then
			local storeItem = storeLookup[itemId]
			if not storeItem or (storeItem.secondPrice and storeItem.secondPrice > 0) then
				table_insert(warnings, string.format(LocaleGet("AUTO_BUY_PET_FOOD_NOT_AVAILABLE"), itemInfo.name))
			else
				local toBuy = missing
				if storeItem.maxHeap and storeItem.maxHeap > 0 then
					toBuy = math_min(toBuy, storeItem.maxHeap)
				end
				if storeItem.stock and storeItem.stock > 0 then
					toBuy = math_min(toBuy, storeItem.stock)
				end

				local insufficient = false
				if storeItem.price and storeItem.price > 0 and GetPlayerMoney then
					local playerMoney = GetPlayerMoney("copper") or 0
					local affordable = math_floor(playerMoney / storeItem.price)
					if affordable < toBuy then
						toBuy = affordable
						if toBuy < missing then
							insufficient = true
						end
					end
				end

				if toBuy > 0 then
					if AutoBuy_SafeStoreBuy(storeItem.index, toBuy) then
						local itemTemplate = LocaleGet("AUTO_BUY_PET_FOOD_ITEM")
						if itemTemplate == "AUTO_BUY_PET_FOOD_ITEM" then
							itemTemplate = "%dx %s"
						end
						table_insert(purchased, string.format(itemTemplate, toBuy, itemInfo.name))
					else
						table_insert(warnings, string.format(LocaleGet("AUTO_BUY_PET_FOOD_FAILED"), itemInfo.name))
					end
				elseif insufficient then
					table_insert(warnings, string.format(LocaleGet("AUTO_BUY_PET_FOOD_INSUFFICIENT_FUNDS"), itemInfo.name))
				else
					table_insert(warnings, string.format(LocaleGet("AUTO_BUY_PET_FOOD_NOT_AVAILABLE"), itemInfo.name))
				end
			end
		end
	end

	if #purchased > 0 then
		local header = LocaleGet("AUTO_BUY_PET_FOOD_HEADER")
		if header == "AUTO_BUY_PET_FOOD_HEADER" then
			header = "[ZZPetSummCheck]"
		end
		local summaryTemplate = LocaleGet("AUTO_BUY_PET_FOOD_SUMMARY")
		if summaryTemplate == "AUTO_BUY_PET_FOOD_SUMMARY" then
			summaryTemplate = "Auto-buy: %s"
		end
		local message = string.format("%s %s", header, string.format(summaryTemplate, table_concat(purchased, ", ")))
		Lib.Print(message, System, true)
	end

	for _, warning in ipairs(warnings) do
		Lib.Print(warning, System, true)
	end
end

function AutoBuyPetFood.OnStoreOpen()
	AutoBuy_Reset()
	if not AutoBuy_ShouldRun() then
		return
	end
	AutoBuy_Schedule(true)
end

function AutoBuyPetFood.OnStoreClose()
	AutoBuy_Reset()
end

function AutoBuyPetFood.OnStoreItemsUpdated()
	if not AutoBuy_ShouldRun() then
		return
	end
	if AutoBuyPetFood.hasRunForCurrentStore then
		return
	end
	AutoBuy_Schedule(false)
end

local function RegisterEvents()
	if AutoBuyPetFood.eventsRegistered then
		return
	end
	Lib.Event.Register("STORE_OPEN", AutoBuyPetFood.OnStoreOpen, EVENT_KEYS.STORE_OPEN)
	Lib.Event.Register("STORE_CLOSE", AutoBuyPetFood.OnStoreClose, EVENT_KEYS.STORE_CLOSE)
	Lib.Event.Register("UPDATE_STORE_SELL_ITEMS", AutoBuyPetFood.OnStoreItemsUpdated, EVENT_KEYS.STORE_ITEMS)
	AutoBuyPetFood.eventsRegistered = true
end

local function UnregisterEvents()
	if not AutoBuyPetFood.eventsRegistered then
		return
	end
	Lib.Event.Unregister("STORE_OPEN", EVENT_KEYS.STORE_OPEN)
	Lib.Event.Unregister("STORE_CLOSE", EVENT_KEYS.STORE_CLOSE)
	Lib.Event.Unregister("UPDATE_STORE_SELL_ITEMS", EVENT_KEYS.STORE_ITEMS)
	AutoBuyPetFood.eventsRegistered = false
end

function AutoBuyPetFood.SetEnabled(enabled)
	local shouldEnable = enabled == true
	if shouldEnable then
		AutoBuyPetFood.enabled = true
		RegisterEvents()
		AutoBuy_Reset()
	else
		AutoBuyPetFood.enabled = false
		AutoBuy_Reset()
		UnregisterEvents()
	end
end

return AutoBuyPetFood


