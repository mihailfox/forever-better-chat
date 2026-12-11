local _, NS = ...

-- Blizzard builds the visible channel prefixes from these global format strings.
-- Replacing the bracketed tag keeps the existing channel hyperlink and formatting.
local formatByShortName = {
    GUILD = "CHAT_GUILD_GET",
    OFFICER = "CHAT_OFFICER_GET",
    PARTY = "CHAT_PARTY_GET",
    PARTY_LEADER = "CHAT_PARTY_LEADER_GET",
    INSTANCE_CHAT = "CHAT_INSTANCE_CHAT_GET",
    INSTANCE_CHAT_LEADER = "CHAT_INSTANCE_CHAT_LEADER_GET",
    RAID = "CHAT_RAID_GET",
    RAID_LEADER = "CHAT_RAID_LEADER_GET",
    RAID_WARNING = "CHAT_RAID_WARNING_GET",
    WHISPER = "CHAT_WHISPER_GET",
    WHISPER_INFORM = "CHAT_WHISPER_INFORM_GET",
}

local sendFormatByShortName = {
    SAY = "CHAT_SAY_SEND",
    GUILD = "CHAT_GUILD_SEND",
    OFFICER = "CHAT_OFFICER_SEND",
    PARTY = "CHAT_PARTY_SEND",
    PARTY_LEADER = "CHAT_PARTY_LEADER_SEND",
    INSTANCE_CHAT = "CHAT_INSTANCE_CHAT_SEND",
    INSTANCE_CHAT_LEADER = "CHAT_INSTANCE_CHAT_LEADER_SEND",
    RAID = "CHAT_RAID_SEND",
    RAID_LEADER = "CHAT_RAID_LEADER_SEND",
    RAID_WARNING = "CHAT_RAID_WARNING_SEND",
}

local originalFormatStrings = {}
local originalSendFormatStrings = {}

local function ReplaceFormatLabel(format, short)
    local updated, count = format:gsub("(%[)[^%]]*(%])", function(open, close)
        return open .. short .. close
    end, 1)
    return updated, count
end

local function ReplaceSendLabel(format, short)
    local colon = format:find(":", 1, true)
    if not colon then return format end

    local leadingWhitespace = format:match("^(%s*)") or ""
    return leadingWhitespace .. short .. format:sub(colon)
end

function NS.ApplyChannelNames()
    for shortNameKey, globalName in pairs(formatByShortName) do
        local current = _G[globalName]
        if not originalFormatStrings[globalName] and type(current) == "string" then
            originalFormatStrings[globalName] = current
        end

        local original = originalFormatStrings[globalName]
        if original then
            local updated = original
            local short = NS.db.shortenChannels and NS.db.shortNames[shortNameKey]
            if short and short ~= "" then
                updated = ReplaceFormatLabel(original, short)
            end
            _G[globalName] = updated
        end
    end

    -- Edit-box headers use *_SEND strings, while incoming messages use
    -- *_GET strings. Keep both sets of visible channel labels in sync.
    for shortNameKey, globalName in pairs(sendFormatByShortName) do
        local current = _G[globalName]
        if not originalSendFormatStrings[globalName] and type(current) == "string" then
            originalSendFormatStrings[globalName] = current
        end

        local original = originalSendFormatStrings[globalName]
        if original then
            local updated = original
            local short = NS.db.shortenChannels and NS.db.shortNames[shortNameKey]
            if short and short ~= "" then
                updated = ReplaceSendLabel(original, short)
            end
            _G[globalName] = updated
        end
    end

    if NS.RefreshEditBoxHeaders then
        NS.RefreshEditBoxHeaders()
    elseif ACTIVE_CHAT_EDIT_BOX and type(ChatEdit_UpdateHeader) == "function" then
        ChatEdit_UpdateHeader(ACTIVE_CHAT_EDIT_BOX)
    end
end

local function GetWorldChannelAbbreviation(channelName)
    if not channelName then return nil end

    for name, short in pairs(NS.db.worldChannelNames or {}) do
        if name:lower() == channelName:lower() then
            return short
        end
    end
    return nil
end

local function ShortenWorldChannelName(channelName)
    if type(channelName) ~= "string" then return channelName end

    local channelIndex, label = channelName:match("^(%d+%.%s*)(.+)$")
    if not label then
        label = channelName
        channelIndex = ""
    end

    local channel, location = label:match("^%s*(.-)%s+%-%s+(.+)%s*$")
    if not channel then
        channel = label:match("^%s*(.-)%s*$")
    end

    local short = GetWorldChannelAbbreviation(channel)
    if not short or short == "" then
        return channelName
    end

    return channelIndex .. short .. (location and ("-" .. location) or "")
end

local function GetPendingChannelNumber(editBox)
    if not editBox or not editBox.GetText then return nil end

    local text = editBox:GetText()
    if type(text) ~= "string" then return nil end

    -- While a numeric channel command is being entered, show its full channel
    -- name as a preview. Do not abbreviate the name before the channel is set.
    local number, remainder = text:match("^%s*/(%d+)(.*)$")
    if not number or (remainder ~= "" and not remainder:match("^%s")) then
        return nil
    end

    return tonumber(number)
end

local function GetEditBoxHeader(editBox)
    local header = editBox.header
    if not header and editBox.GetName then
        local name = editBox:GetName()
        if name then header = _G[name .. "Header"] end
    end
    return header
end

local function RefreshEditBoxHeaderLayout(editBox)
    if NS.RefreshEditBoxHeaderLayout then
        NS.RefreshEditBoxHeaderLayout(editBox)
    end
end

local function UpdateWorldChannelEditBoxHeader(editBox)
    if not editBox or not NS.db or not GetChannelName then
        return
    end

    local showChannelNumber = NS.db.editBoxShowChannelNumber == true

    if showChannelNumber then
        local pendingChannelNumber = GetPendingChannelNumber(editBox)
        if pendingChannelNumber then
            local channel, channelName, _, isCommunitiesChannel = GetChannelName(pendingChannelNumber)
            local header = GetEditBoxHeader(editBox)
            if channel and channelName and not isCommunitiesChannel and header and header.SetText then
                -- Keep the full joined name visible while the user is entering
                -- /<channel number>. The native header suffix supplies ": ".
                local fullChannelName = channelName:match("^%s*%d+%.%s*(.+)$") or channelName
                header:SetText("/" .. tostring(channel) .. " " .. fullChannelName)
                editBox.fbcChannelSelectionPreview = true
                RefreshEditBoxHeaderLayout(editBox)
                return
            end
        end
    end

    editBox.fbcChannelSelectionPreview = nil

    if not showChannelNumber and not NS.db.shortenWorldChannels then
        return
    end

    local chatType
    if editBox.GetChatType then
        chatType = editBox:GetChatType()
    elseif editBox.GetAttribute then
        chatType = editBox:GetAttribute("chatType")
    end
    if chatType ~= "CHANNEL" then return end

    -- Mainline/Forever exposes GetChannelTarget(); legacy clients store it as an attribute.
    local channelTarget
    if editBox.GetChannelTarget then
        channelTarget = editBox:GetChannelTarget()
    elseif editBox.GetAttribute then
        channelTarget = editBox:GetAttribute("channelTarget")
    end
    if channelTarget == nil then return end

    local channel, channelName, instanceID, isCommunitiesChannel = GetChannelName(channelTarget)
    if not channel or not channelName or isCommunitiesChannel then return end

    local shortenedName
    if showChannelNumber then
        -- headerSuffix adds the native ": " after this bracketed channel ID.
        shortenedName = "[" .. tostring(channel) .. "]"
    else
        shortenedName = ShortenWorldChannelName(channelName)
        if shortenedName == channelName then return end

        if instanceID and instanceID > 0 then
            shortenedName = shortenedName .. " " .. instanceID
        end
    end

    local header = GetEditBoxHeader(editBox)
    if header then
        if showChannelNumber and header.SetText then
            header:SetText(shortenedName)
        elseif header.SetFormattedText and type(CHAT_CHANNEL_SEND) == "string" then
            header:SetFormattedText(CHAT_CHANNEL_SEND, channel, shortenedName)
        end

        RefreshEditBoxHeaderLayout(editBox)
    end
end

local function HandleWorldChannelEditBoxTextChanged(editBox)
    if not editBox or not NS.db or NS.db.editBoxShowChannelNumber ~= true then
        return
    end

    local pendingChannelNumber = GetPendingChannelNumber(editBox)
    if pendingChannelNumber and GetChannelName then
        local channel, channelName, _, isCommunitiesChannel = GetChannelName(pendingChannelNumber)
        if channel and channelName and not isCommunitiesChannel then
            UpdateWorldChannelEditBoxHeader(editBox)
            return
        end
    end

    if editBox.fbcChannelSelectionPreview then
        -- Clear a stale full-name preview when the command is edited or applied.
        if type(editBox.UpdateHeader) == "function" then
            editBox:UpdateHeader()
        elseif type(ChatEdit_UpdateHeader) == "function" then
            editBox.fbcChannelSelectionPreview = nil
            ChatEdit_UpdateHeader(editBox)
        else
            editBox.fbcChannelSelectionPreview = nil
            UpdateWorldChannelEditBoxHeader(editBox)
        end
    end
end

local function HookWorldChannelHeader(editBox)
    if not editBox then return end

    if not editBox.fbcWorldChannelTextHooked and editBox.HookScript then
        editBox:HookScript("OnTextChanged", HandleWorldChannelEditBoxTextChanged)
        editBox.fbcWorldChannelTextHooked = true
    end

    if editBox.fbcWorldChannelHeaderHooked or not hooksecurefunc then return end

    if type(editBox.UpdateHeader) == "function" then
        -- Forever/Mainline updates channel labels through the per-instance mixin method.
        hooksecurefunc(editBox, "UpdateHeader", UpdateWorldChannelEditBoxHeader)
        editBox.fbcWorldChannelHeaderHooked = true
    end
end

local function InstallWorldChannelHeaderHooks()
    for index = 1, (NUM_CHAT_WINDOWS or 10) do
        local frame = _G["ChatFrame" .. index]
        if frame and frame.editBox then
            HookWorldChannelHeader(frame.editBox)
        end
    end

    if FCF_IterateActiveChatWindows then
        FCF_IterateActiveChatWindows(function(frame)
            if frame and frame.editBox then
                HookWorldChannelHeader(frame.editBox)
            end
        end)
    end
end

function NS.RefreshEditBoxHeaders()
    local function Refresh(editBox)
        if not editBox then return end

        HookWorldChannelHeader(editBox)
        if type(editBox.UpdateHeader) == "function" then
            editBox:UpdateHeader()
        elseif type(ChatEdit_UpdateHeader) == "function" then
            ChatEdit_UpdateHeader(editBox)
        else
            UpdateWorldChannelEditBoxHeader(editBox)
        end
    end

    for index = 1, (NUM_CHAT_WINDOWS or 10) do
        local frame = _G["ChatFrame" .. index]
        if frame and frame.editBox then
            Refresh(frame.editBox)
        end
    end

    if FCF_IterateActiveChatWindows then
        FCF_IterateActiveChatWindows(function(frame)
            if frame and frame.editBox then
                Refresh(frame.editBox)
            end
        end)
    end
end

local function Filter(_, event, message, sender, language, channelName, ...)
    if event ~= "CHAT_MSG_CHANNEL" or not NS.db or not NS.db.shortenWorldChannels then
        return false
    end

    local shortenedChannelName = ShortenWorldChannelName(channelName)
    if shortenedChannelName ~= channelName then
        -- CHAT_MSG_CHANNEL arg4 is the displayed channel name (for example
        -- "1. General - Orgrimmar"); arg1 is only the message body.
        return false, message, sender, language, shortenedChannelName, ...
    end

    return false
end

function NS.InitChannelNames()
    InstallWorldChannelHeaderHooks()

    -- Legacy fallback: clients with the old global header updater.
    if hooksecurefunc and type(ChatEdit_UpdateHeader) == "function" then
        hooksecurefunc("ChatEdit_UpdateHeader", UpdateWorldChannelEditBoxHeader)
    end

    NS.ApplyChannelNames()

    if not ChatFrame_AddMessageEventFilter then
        NS.Print("Channel shortening is unavailable on this client build.")
        return
    end

    ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL", Filter)

    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    watcher:RegisterEvent("UPDATE_CHAT_WINDOWS")
    watcher:SetScript("OnEvent", function()
        InstallWorldChannelHeaderHooks()
        NS.ApplyChannelNames()
    end)
end
