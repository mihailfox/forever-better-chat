local _, NS = ...

local OUTGOING_EVENTS = {
    CHAT_MSG_WHISPER_INFORM = true,
    CHAT_MSG_BN_WHISPER_INFORM = true,
    CHAT_MSG_BN_BROADCAST_INFORM = true,
    CHAT_MSG_BN_INLINE_TOAST_BROADCAST_INFORM = true,
}

local function GetFrameName(chatFrame)
    return chatFrame and chatFrame.GetName and chatFrame:GetName()
end

function NS.GetChatTabNotificationSettings(chatFrame)
    local frameName = GetFrameName(chatFrame)
    if not frameName or not NS.db then return nil end

    local allSettings = NS.db.chatTabNotifications
    if type(allSettings) ~= "table" then
        allSettings = {}
        NS.db.chatTabNotifications = allSettings
    end

    local settings = allSettings[frameName]
    if type(settings) ~= "table" then
        settings = {}
        allSettings[frameName] = settings
    end

    -- New chat-tab notifications are opt-in. This also safely initializes
    -- settings for chat windows created after the addon was first installed.
    if settings.flash == nil then settings.flash = false end
    if settings.sound == nil then settings.sound = false end
    if settings.soundKit == nil then
        settings.soundKit = SOUNDKIT and SOUNDKIT.TELL_MESSAGE or 3081
    end

    settings.flash = settings.flash == true or settings.flash == 1
    settings.sound = settings.sound == true or settings.sound == 1
    if settings.enabled == nil then
        -- Preserve the previous behavior for existing profiles: a tab is
        -- enabled when at least one notification mode was already selected.
        settings.enabled = settings.flash or settings.sound
    else
        settings.enabled = settings.enabled == true or settings.enabled == 1
    end
    settings.soundKit = tonumber(settings.soundKit) or (SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081

    return settings
end

function NS.SetChatTabNotificationsEnabled(chatFrame, enabled)
    local settings = NS.GetChatTabNotificationSettings(chatFrame)
    if not settings then return end

    settings.enabled = enabled == true
    if settings.enabled and not settings.flash and not settings.sound then
        -- A newly enabled tab needs at least one delivery mode. Flashing is
        -- the least intrusive default and can be changed in Chat Notifications.
        settings.flash = true
    end

    return settings
end

local function ChatFrameReceivesChannel(chatFrame, args)
    -- Channel messages are routed by channelList rather than by a normal
    -- message group. Match the destination channel directly.
    local zoneChannelID = tonumber(args[7])
    local channelName = args[9]
    local channelList = chatFrame.channelList
    if type(channelList) ~= "table" then return false end

    for index, subscribedName in pairs(channelList) do
        if type(subscribedName) == "string" then
            local subscribedZoneID = chatFrame.zoneChannelList
                and tonumber(chatFrame.zoneChannelList[index])
            if zoneChannelID and zoneChannelID > 0 and subscribedZoneID == zoneChannelID then
                return true
            end
            if type(channelName) == "string"
                and subscribedName:upper() == channelName:upper() then
                return true
            end
        end
    end

    return false
end

local function ChatFrameReceivesWhisper(chatFrame, event, args)
    if event ~= "CHAT_MSG_WHISPER" and event ~= "CHAT_MSG_BN_WHISPER" then
        return true
    end

    local sender = args[2]
    if type(sender) ~= "string" then return false end
    sender = sender:lower()

    if type(chatFrame.privateMessageList) == "table"
        and not chatFrame.privateMessageList[sender] then
        return false
    end

    if type(chatFrame.excludePrivateMessageList) == "table"
        and chatFrame.excludePrivateMessageList[sender] then
        return false
    end

    return true
end

local function ChatFrameReceivesMessage(chatFrame, event, args)
    if event == "CHAT_MSG_CHANNEL" then
        return ChatFrameReceivesChannel(chatFrame, args)
    end

    if not NS.ChatFrameReceivesEvent(chatFrame, event) then
        return false
    end

    return ChatFrameReceivesWhisper(chatFrame, event, args)
end

local function NormalizeRealmName(name)
    return string.lower((name or ""):gsub("[%s%-]", ""))
end

-- PARTY and GUILD events are raised for both incoming messages and the
-- player's own server echo. Those echoes are visible in chat but should not
-- generate a new-message alert.
local function IsPlayerMessage(args)
    local sender = args[2]
    if type(sender) ~= "string" or sender == "" or not _G.UnitName then
        return false
    end

    local playerName, playerRealm = _G.UnitName("player")
    if type(playerName) ~= "string" or playerName == "" then
        return false
    end

    local senderName, senderRealm = sender:match("^([^-]+)%-(.+)$")
    senderName = senderName or sender
    if string.lower(senderName) ~= string.lower(playerName) then
        return false
    end

    if senderRealm then
        playerRealm = playerRealm or (_G.GetRealmName and _G.GetRealmName())
        if playerRealm and playerRealm ~= ""
            and NormalizeRealmName(senderRealm) ~= NormalizeRealmName(playerRealm) then
            return false
        end
    end

    return true
end

local function PlayNotificationSound(soundKit)
    if PlaySound then
        PlaySound(soundKit or (SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081, "Master")
    end
end

local function HandleChatMessage(_, event, ...)
    local notifications = NS.db and NS.db.chatTabNotifications
    if not notifications or NS.db.notificationsEnabled == false then return end

    -- Capture the event payload before entering the frame iterator. Lua 5.1
    -- does not allow using a vararg directly inside a nested callback.
    local args = { ... }

    -- Ignore local echoes from party, guild, channel, and other chat types.
    if IsPlayerMessage(args) then return end

    local soundToPlay
    NS.ForEachNotificationChatFrame(function(chatFrame)
        local settings = NS.GetChatTabNotificationSettings(chatFrame)
        if settings and settings.enabled and (settings.flash or settings.sound)
            and ChatFrameReceivesMessage(chatFrame, event, args) then
            if settings.flash then
                NS.FlashChatTab(chatFrame)
            end
            if settings.sound and not soundToPlay then
                soundToPlay = settings.soundKit
            end
        end
    end)

    -- One sound per incoming message, even when multiple configured tabs
    -- subscribe to the same event. Use the first matching tab with sound
    -- enabled, so overlapping subscriptions never create stacked alerts.
    if soundToPlay then
        PlayNotificationSound(soundToPlay)
    end
end

function NS.InitChatNotifications()
    local eventFrame = CreateFrame("Frame")
    local registeredEvents = {
        CHAT_MSG_CHANNEL = true,
    }

    -- The client's chat-group definitions are the source of truth for the
    -- message events that can be routed to a chat window.
    for _, events in pairs(ChatTypeGroup or {}) do
        for _, event in pairs(events) do
            if type(event) == "string" and event:match("^CHAT_MSG_")
                and not OUTGOING_EVENTS[event] then
                registeredEvents[event] = true
            end
        end
    end

    for event in pairs(registeredEvents) do
        -- Some builds omit events that exist in another client build.
        pcall(eventFrame.RegisterEvent, eventFrame, event)
    end

    eventFrame:SetScript("OnEvent", HandleChatMessage)
end
