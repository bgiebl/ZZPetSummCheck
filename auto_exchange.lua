------------------------------------------------------------
-- AUTO EXCHANGE MODULE -------------------------------------
------------------------------------------------------------
local Plugin = ZZPetSummCheck
if not Plugin then
	return
end

local Core = Plugin.Core
local AutoExchange = Core.AutoExchange or {}
Core.AutoExchange = AutoExchange

local Constants = Plugin.Constants or {}
local GOLD_EGG_ITEM_ID = Constants.GOLD_EGG_ITEM_ID or 204792

local string_lower = string.lower
local math_max = math.max

AutoExchange.enabled = AutoExchange.enabled or false
AutoExchange.state = AutoExchange.state or { phase = 0, lastHandled = 0 }

local function normalize(text)
	if type(text) ~= "string" then
		return ""
	end
	return string_lower(text)
end

local function NameContains(text, keyword)
	return string.find(normalize(text), keyword, 1, true) ~= nil
end

local function UnitIsPykesile(unit)
	if type(UnitExists) ~= "function" or not UnitExists(unit) then
		return false
	end
	local name = UnitName(unit)
	return NameContains(name, "pykesile")
end

local function IsTalkingToPykesile()
	local speakName = type(GetSpeakObjName) == "function" and GetSpeakObjName() or ""
	if NameContains(speakName, "pykesile") then
		return true
	end
	return UnitIsPykesile("npc") or UnitIsPykesile("questnpctarget") or UnitIsPykesile("target")
end

local function HasGoldEggs()
	if type(GetBagItemCount) ~= "function" then
		return false
	end
	return (GetBagItemCount(GOLD_EGG_ITEM_ID) or 0) > 0
end

local function resetState()
	AutoExchange.state.phase = 0
	AutoExchange.state.lastHandled = 0
end

local function announceNoGoldEggs()
	if AutoExchange.noGoldEggsWarned then
		return
	end
	if DEFAULT_CHAT_FRAME and Plugin.Locale and Plugin.Locale.Get then
		DEFAULT_CHAT_FRAME:AddMessage("|cffffd700[ZZPetSummCheck]|r "..Plugin.Locale.Get("AUTO_EXCHANGE_NO_POTIONS"))
	end
	AutoExchange.noGoldEggsWarned = true
end

local function consumeEvent()
	return true
end

local function processDialog()
	if not AutoExchange.enabled then
		resetState()
		return false
	end

	if not IsTalkingToPykesile() then
		resetState()
		return false
	end

	if not HasGoldEggs() then
		announceNoGoldEggs()
		resetState()
		return false
	end

	AutoExchange.noGoldEggsWarned = false

	if AutoExchange.state.phase == 0 then
		AutoExchange.state.phase = 1
		AutoExchange.state.lastHandled = GetTime and GetTime() or 0
		if type(ChoiceOption) == "function" then
			ChoiceOption(3)
			return consumeEvent()
		end
	else
		AutoExchange.state.phase = 0
		AutoExchange.state.lastHandled = GetTime and GetTime() or 0
		if type(ChoiceOption) == "function" then
			ChoiceOption(2)
			return consumeEvent()
		end
	end

	return false
end

local function dispatchSpeakOption(this, event, title)
	if event == "SHOW_QUESTLIST" then
		local handled = processDialog()
		if handled then
			return
		end
	end

	if AutoExchange.originalSpeakOption then
		return AutoExchange.originalSpeakOption(this, event, title)
	end
end

local function hookSpeakOptionFrame()
	if AutoExchange.hooked then
		return
	end

	AutoExchange.originalSpeakOption = OnEvent_SpeakOptionFrame
	OnEvent_SpeakOptionFrame = dispatchSpeakOption

	AutoExchange.originalSpeakHide = SpeakFrame_Hide
	SpeakFrame_Hide = function()
		resetState()
		if AutoExchange.originalSpeakHide then
			AutoExchange.originalSpeakHide()
		end
	end

	AutoExchange.hooked = true
end

function AutoExchange.SetEnabled(enabled)
	AutoExchange.enabled = enabled and true or false
	if AutoExchange.enabled then
		hookSpeakOptionFrame()
	else
		resetState()
	end
end

function AutoExchange.IsEnabled()
	return AutoExchange.enabled
end

hookSpeakOptionFrame()

return AutoExchange

