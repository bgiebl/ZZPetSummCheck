------------------------------------------------------------
-- MESSAGE SUPPRESSION MODULE -------------------------------
------------------------------------------------------------
local Plugin = ZZPetSummCheck
if not Plugin then
	return
end

local Lib = ZZLibrary
local Suppression = Plugin.Core.Suppression or {}
Plugin.Core.Suppression = Suppression

local DEFAULT_DURATION = 3

local state = {
	hooksActive = false,
	chatHook = nil,
	warningHook = nil,
	cancelTime = 0,
	suppressedUntil = 0,
}

local function IsActive()
	return state.suppressedUntil ~= 0 and type(GetTime) == "function" and GetTime() < state.suppressedUntil
end

local function ClearHooks()
	Lib.Timer.Remove(state.timerKey or "")
	if state.chatHook then
		DEFAULT_CHAT_FRAME.AddMessage = state.chatHook
		state.chatHook = nil
	end
	if state.warningHook then
		WarningFrame.AddMessage = state.warningHook
		state.warningHook = nil
	end
	state.hooksActive = false
	state.suppressedUntil = 0
	state.timerKey = nil
end

function Suppression.SuppressChatMessages(frame, message, ...)
	local matchers = Suppression.Matchers or {}
	if IsActive() and type(message) == "string" then
		for _, matcher in ipairs(matchers) do
			if matcher and matcher ~= "" and string.find(message, matcher, 1, true) then
				return
			end
		end
	end
	if state.chatHook then
		return state.chatHook(frame, message, ...)
	end
end

function Suppression.SuppressWarningMessages(frame, message, ...)
	local warningMatchers = Suppression.WarningMatchers or {}
	if IsActive() and type(message) == "string" then
		for _, matcher in ipairs(warningMatchers) do
			if matcher and matcher ~= "" and string.find(message, matcher, 1, true) then
				return
			end
		end
	end
	if state.warningHook then
		return state.warningHook(frame, message, ...)
	end
end

function Suppression.Enable(duration, timerKey)
	duration = duration or DEFAULT_DURATION
	state.timerKey = timerKey
	if not state.chatHook then
		state.chatHook = DEFAULT_CHAT_FRAME.AddMessage
		DEFAULT_CHAT_FRAME.AddMessage = Suppression.SuppressChatMessages
	end
	if not state.warningHook then
		state.warningHook = WarningFrame.AddMessage
		WarningFrame.AddMessage = Suppression.SuppressWarningMessages
	end
	local now = type(GetTime) == "function" and GetTime() or 0
	state.suppressedUntil = math.max(state.suppressedUntil or 0, now + duration)
	if timerKey then
		Lib.Timer.Remove(timerKey)
	end
	Lib.Timer.Add({duration}, function()
		local current = type(GetTime) == "function" and GetTime() or 0
		if current >= state.suppressedUntil then
			ClearHooks()
		end
	end, timerKey)
end

function Suppression.ManualExtend(newDeadline)
	state.suppressedUntil = math.max(state.suppressedUntil or 0, newDeadline or 0)
end

function Suppression.Disable()
	state.cancelTime = GetTime and GetTime() or 0
	state.suppressedUntil = 0
	ClearHooks()
end

function Suppression.SetMatchers(chatMatchers, warningMatchers)
	Suppression.Matchers = chatMatchers or {}
	Suppression.WarningMatchers = warningMatchers or {}
end

function Suppression.GetState()
	return state
end

return Suppression

