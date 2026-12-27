local _, NS = ...

local MAX_PREVIEW_MESSAGES = 5
local PREVIEW_LINE_HEIGHT = 18
local PREVIEW_PADDING = 8

local CHAT_TYPE_ALIASES = {
    BN_WHISPER = "WHISPER",
    BN_WHISPER_INFORM = "WHISPER",
    WHISPER_INFORM = "WHISPER",
    SMART_WHISPER = "WHISPER",
    PARTY_LEADER = "PARTY",
    INSTANCE_CHAT_LEADER = "INSTANCE_CHAT",
    RAID_LEADER = "RAID",
    BATTLEGROUND_LEADER = "BATTLEGROUND",
    TEXT_EMOTE = "EMOTE",
}

local SUPPORTED_CHAT_TYPES = {
    WHISPER = true,
    PARTY = true,
    INSTANCE_CHAT = true,
    RAID = true,
    RAID_WARNING = true,
    GUILD = true,
    OFFICER = true,
    SAY = true,
    YELL = true,
    EMOTE = true,
    BATTLEGROUND = true,
}

local messageHistory = {}
local previewFrame
local visibleContextKey
local visibleEditBox

local function IsSecretValue(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

local function NormalizeChatType(chatType)
    if type(chatType) ~= "string" then return nil end
    chatType = CHAT_TYPE_ALIASES[chatType] or chatType
    return SUPPORTED_CHAT_TYPES[chatType] and chatType or nil
end

local function NormalizeChannelName(channelName)
    if type(channelName) ~= "string" or IsSecretValue(channelName) then
        return nil
    end

    local normalized = channelName:gsub("^%s*%d+%.%s*", "")
    normalized = normalized:gsub("%s+%-%s+.*$", "")
    normalized = normalized:match("^%s*(.-)%s*$")
    if normalized == "" then return nil end
    return normalized
end

function NS.GetChatPreviewChannelKey(channelName)
    local normalized = NormalizeChannelName(channelName)
    return normalized and normalized:lower() or nil
end

function NS.GetJoinedChatPreviewChannels()
    local channels = {}
    local seen = {}

    if type(GetChannelName) ~= "function" then
        return channels
    end

    local maximum = tonumber(MAX_WOW_CHAT_CHANNELS) or 20
    for index = 1, maximum do
        local localID, channelName, _, isCommunitiesChannel = GetChannelName(index)
        if type(localID) == "number"
            and type(channelName) == "string"
            and channelName ~= ""
            and not IsSecretValue(channelName)
            and isCommunitiesChannel ~= true then
            local key = NS.GetChatPreviewChannelKey(channelName)
            if key and not seen[key] then
                seen[key] = true
                channels[#channels + 1] = {
                    key = key,
                    label = channelName,
                    localID = localID,
                }
            end
        end
    end

    table.sort(channels, function(left, right)
        return left.label:lower() < right.label:lower()
    end)

    return channels
end

local function GetPreviewSettings()
    local settings = NS.db and NS.db.messagePreview
    if type(settings) ~= "table" then return nil end
    return settings
end

local function GetMessageLimit()
    local settings = GetPreviewSettings()
    local count = settings and tonumber(settings.maxMessages) or 0
    return math.max(0, math.min(MAX_PREVIEW_MESSAGES, math.floor(count)))
end

local function IsPreviewEnabledForContext(context)
    local settings = GetPreviewSettings()
    if not settings or settings.enabled ~= true or GetMessageLimit() == 0 then
        return false
    end

    if context.kind == "CHANNEL" then
        return settings.channels and settings.channels[context.channelKey] == true
    end

    return settings.chatTypes and settings.chatTypes[context.chatType] == true
end

local function NormalizeWhisperTarget(target)
    if type(target) ~= "string" or target == "" or IsSecretValue(target) then
        return nil
    end

    if type(Ambiguate) == "function" then
        target = Ambiguate(target, "none")
    end

    if type(target) ~= "string" or target == "" or IsSecretValue(target) then
        return nil
    end

    return target:lower()
end

local function GetChannelContext(channelTarget)
    if channelTarget == nil or type(GetChannelName) ~= "function" then
        return nil
    end

    local _, channelName, _, isCommunitiesChannel = GetChannelName(channelTarget)
    if type(channelName) ~= "string" or channelName == ""
        or IsSecretValue(channelName) or isCommunitiesChannel == true then
        return nil
    end

    local channelKey = NS.GetChatPreviewChannelKey(channelName)
    if not channelKey then return nil end

    return {
        key = "CHANNEL:" .. channelKey,
        kind = "CHANNEL",
        channelKey = channelKey,
        label = channelName,
    }
end

local function GetContextFromEditBox(editBox)
    if not editBox or not editBox.GetAttribute then return nil end

    local chatType = editBox:GetAttribute("chatType")
    if chatType == "CHANNEL" then
        local channelTarget = editBox:GetAttribute("channelTarget")
        if type(ChatEdit_GetChannelTarget) == "function" then
            local resolvedTarget = ChatEdit_GetChannelTarget(editBox)
            if resolvedTarget and resolvedTarget ~= 0 then
                channelTarget = resolvedTarget
            end
        end
        return GetChannelContext(channelTarget)
    end

    chatType = NormalizeChatType(chatType)
    if not chatType then return nil end

    if chatType == "WHISPER" then
        local target = editBox:GetAttribute("tellTarget")
        if (not target or target == "") and type(ChatEdit_GetLastToldTarget) == "function" then
            target = ChatEdit_GetLastToldTarget()
        end

        local normalizedTarget = NormalizeWhisperTarget(target)
        if not normalizedTarget then return nil end

        return {
            key = "WHISPER:" .. normalizedTarget,
            kind = "CHAT_TYPE",
            chatType = "WHISPER",
            label = target,
        }
    end

    return {
        key = "CHAT_TYPE:" .. chatType,
        kind = "CHAT_TYPE",
        chatType = chatType,
        label = chatType,
    }
end

local function GetEventContext(event, args)
    if event == "CHAT_MSG_CHANNEL" then
        local channelName = args[9]
        if type(channelName) ~= "string" or channelName == "" then
            channelName = args[4]
        end

        local channelKey = NS.GetChatPreviewChannelKey(channelName)
        if not channelKey then return nil end

        return {
            key = "CHANNEL:" .. channelKey,
            kind = "CHANNEL",
            channelKey = channelKey,
        }
    end

    local eventType = event:match("^CHAT_MSG_(.+)$")
    local chatType = NormalizeChatType(eventType)
    if not chatType then return nil end

    if chatType == "WHISPER" then
        local normalizedTarget = NormalizeWhisperTarget(args[2])
        if not normalizedTarget then return nil end

        return {
            key = "WHISPER:" .. normalizedTarget,
            kind = "CHAT_TYPE",
            chatType = "WHISPER",
        }
    end

    return {
        key = "CHAT_TYPE:" .. chatType,
        kind = "CHAT_TYPE",
        chatType = chatType,
    }
end

local function IsPlayerSender(sender, event)
    if event == "CHAT_MSG_WHISPER_INFORM" or event == "CHAT_MSG_BN_WHISPER_INFORM" then
        return true
    end

    if type(sender) ~= "string" or sender == "" or type(UnitName) ~= "function" then
        return false
    end

    local playerName = UnitName("player")
    if type(playerName) ~= "string" or playerName == "" then
        return false
    end

    if type(Ambiguate) == "function" then
        sender = Ambiguate(sender, "none")
        playerName = Ambiguate(playerName, "none")
    end

    return type(sender) == "string" and sender:lower() == playerName:lower()
end

local function AddMessageToHistory(context, event, message, sender)
    local history = messageHistory[context.key]
    if not history then
        history = {}
        messageHistory[context.key] = history
    end

    if IsPlayerSender(sender, event) then
        sender = "You"
    elseif type(sender) ~= "string" or sender == "" or IsSecretValue(sender) then
        sender = nil
    end

    history[#history + 1] = {
        message = message,
        sender = sender,
    }

    while #history > MAX_PREVIEW_MESSAGES do
        table.remove(history, 1)
    end

    if visibleContextKey == context.key then
        NS.RefreshChatMessagePreview(nil, true)
    end
end

local function HandleChatPreviewMessage(_, event, ...)
    local settings = GetPreviewSettings()
    if not settings or settings.enabled ~= true or GetMessageLimit() == 0 then
        return
    end

    local args = { ... }
    local message = args[1]
    if type(message) ~= "string" or message == "" or IsSecretValue(message) then
        return
    end

    local context = GetEventContext(event, args)
    if not context or not IsPreviewEnabledForContext(context) then
        return
    end

    AddMessageToHistory(context, event, message, args[2])
end

local function HidePreview()
    visibleContextKey = nil
    visibleEditBox = nil
    if previewFrame then
        previewFrame:Hide()
    end
end

local function GetActiveEditBox()
    if type(ChatEdit_GetActiveWindow) == "function" then
        return ChatEdit_GetActiveWindow()
    end
    return _G.ACTIVE_CHAT_EDIT_BOX
end

local function FormatPreviewMessage(record)
    local sender = record.sender
    if type(sender) == "string" and sender ~= "" then
        if sender ~= "You" and type(Ambiguate) == "function" then
            sender = Ambiguate(sender, "short")
        end

        local senderColor = sender == "You" and "|cffffd27f" or "|cff8fc9f4"
        return senderColor .. sender .. ":|r " .. record.message
    end

    return record.message
end

local function CreatePreviewFrame()
    if previewFrame then return previewFrame end
    if not UIParent then return nil end

    local frame = CreateFrame(
        "Frame",
        "ForeverBetterChatMessagePreview",
        UIParent,
        "BackdropTemplate"
    )
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false,
        edgeSize = 10,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    frame:SetBackdropColor(0.015, 0.022, 0.035, 0.88)
    frame:SetBackdropBorderColor(0.22, 0.34, 0.48, 0.8)

    frame.lines = {}
    for index = 1, MAX_PREVIEW_MESSAGES do
        local line = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        line:SetJustifyH("LEFT")
        line:SetWordWrap(false)
        line:SetHeight(PREVIEW_LINE_HEIGHT)
        if line.SetMaxLines then
            line:SetMaxLines(1)
        end
        frame.lines[index] = line
    end

    frame:Hide()
    previewFrame = frame
    return frame
end

function NS.RefreshChatMessagePreview(editBox, force)
    if not previewFrame or not NS.db then return end

    local activeEditBox = GetActiveEditBox()
    if editBox and activeEditBox and editBox ~= activeEditBox then
        return
    end

    local anchorMode = NS.db.editBoxAnchor
    if not anchorMode then
        anchorMode = NS.db.editBoxOnTop and "CHAT_TOP" or "CHAT_BOTTOM"
    end

    local settings = GetPreviewSettings()
    local messageLimit = GetMessageLimit()
    if anchorMode ~= "SCREEN_CENTER"
        or not settings
        or settings.enabled ~= true
        or messageLimit == 0
        or not activeEditBox then
        HidePreview()
        return
    end

    local context = GetContextFromEditBox(activeEditBox)
    if not context or not IsPreviewEnabledForContext(context) then
        HidePreview()
        return
    end

    if not force and visibleContextKey == context.key and visibleEditBox == activeEditBox then
        return
    end

    local history = messageHistory[context.key]
    if not history or #history == 0 then
        HidePreview()
        visibleContextKey = context.key
        visibleEditBox = activeEditBox
        return
    end

    local frame = previewFrame
    local displayCount = math.min(messageLimit, #history)
    local firstIndex = #history - displayCount + 1

    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", activeEditBox, "BOTTOMLEFT", 0, -6)
    frame:SetPoint("TOPRIGHT", activeEditBox, "BOTTOMRIGHT", 0, -6)
    frame:SetHeight((displayCount * PREVIEW_LINE_HEIGHT) + (PREVIEW_PADDING * 2))
    if activeEditBox.GetFrameLevel then
        frame:SetFrameLevel((activeEditBox:GetFrameLevel() or 1) + 1)
    end

    for index = 1, MAX_PREVIEW_MESSAGES do
        local line = frame.lines[index]
        local historyIndex = firstIndex + index - 1
        if index <= displayCount then
            line:ClearAllPoints()
            line:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -PREVIEW_PADDING - ((index - 1) * PREVIEW_LINE_HEIGHT))
            line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -PREVIEW_PADDING - ((index - 1) * PREVIEW_LINE_HEIGHT))
            line:SetText(FormatPreviewMessage(history[historyIndex]))
            line:Show()
        else
            line:Hide()
        end
    end

    visibleContextKey = context.key
    visibleEditBox = activeEditBox
    frame:Show()
end

local function InstallPreviewEditBoxHooks(editBox)
    if not editBox or editBox.fbcMessagePreviewHooks or not editBox.HookScript then
        return
    end

    editBox.fbcMessagePreviewHooks = true
    editBox:HookScript("OnTextChanged", function(self, userInput)
        if userInput and GetActiveEditBox() == self then
            NS.RefreshChatMessagePreview(self, true)
        end
    end)
    editBox:HookScript("OnEditFocusLost", function(self)
        if visibleEditBox == self then
            HidePreview()
        end
    end)
    editBox:HookScript("OnHide", function(self)
        if visibleEditBox == self then
            HidePreview()
        end
    end)
end

local function InstallAllEditBoxes()
    NS.ForEachEditBox(function(editBox)
        InstallPreviewEditBoxHooks(editBox)
    end)
end

local function RegisterPreviewEvents(eventFrame)
    local events = {
        CHAT_MSG_CHANNEL = true,
        CHAT_MSG_WHISPER = true,
        CHAT_MSG_WHISPER_INFORM = true,
        CHAT_MSG_BN_WHISPER = true,
        CHAT_MSG_BN_WHISPER_INFORM = true,
        CHAT_MSG_PARTY = true,
        CHAT_MSG_PARTY_LEADER = true,
        CHAT_MSG_INSTANCE_CHAT = true,
        CHAT_MSG_INSTANCE_CHAT_LEADER = true,
        CHAT_MSG_RAID = true,
        CHAT_MSG_RAID_LEADER = true,
        CHAT_MSG_RAID_WARNING = true,
        CHAT_MSG_GUILD = true,
        CHAT_MSG_OFFICER = true,
        CHAT_MSG_SAY = true,
        CHAT_MSG_YELL = true,
        CHAT_MSG_EMOTE = true,
        CHAT_MSG_TEXT_EMOTE = true,
        CHAT_MSG_BATTLEGROUND = true,
        CHAT_MSG_BATTLEGROUND_LEADER = true,
    }

    for event in pairs(events) do
        pcall(eventFrame.RegisterEvent, eventFrame, event)
    end
end

function NS.InitChatPreview()
    CreatePreviewFrame()

    NS.RegisterEditBoxHeaderUpdater("ChatPreview", 30, function(editBox)
        NS.RefreshChatMessagePreview(editBox, true)
    end)
    NS.RegisterEditBoxFocusUpdater("ChatPreview", 20, function(editBox)
        NS.RefreshChatMessagePreview(editBox, true)
    end)

    local eventFrame = CreateFrame("Frame")
    RegisterPreviewEvents(eventFrame)
    eventFrame:SetScript("OnEvent", HandleChatPreviewMessage)

    local installer = CreateFrame("Frame")
    installer:RegisterEvent("PLAYER_LOGIN")
    installer:RegisterEvent("UPDATE_CHAT_WINDOWS")
    installer:SetScript("OnEvent", InstallAllEditBoxes)
    InstallAllEditBoxes()
end
