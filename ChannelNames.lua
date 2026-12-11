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

local function IsSecretValue(value)
    return type(issecretvalue) == "function" and issecretvalue(value)
end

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

local function TrimWhitespace(value)
    return (value:match("^%s*(.-)%s*$"))
end

local function FormatTradeChannelName(channel, languageAndNumber)
    local tradeName, variantName = channel:match("^%s*(.-)%s*%((.-)%)%s*$")
    if not tradeName then
        tradeName = channel
    end

    if TrimWhitespace(tradeName):lower() ~= "trade" then
        return nil
    end

    local abbreviation = GetWorldChannelAbbreviation("Trade")
    if not abbreviation or abbreviation == "" then
        return nil
    end

    -- Trade (Local) is a standalone channel rather than a language-numbered
    -- subtype. Keep "Local" readable and do not require a suffix such as EN44.
    if variantName and TrimWhitespace(variantName):lower() == "local" then
        if NS.db.tradeChannelIncludeVariant == false then
            return abbreviation
        end
        return abbreviation .. "-Local"
    end

    local variantSuffix = ""
    if NS.db.tradeChannelIncludeVariant ~= false and variantName then
        local firstLetter = variantName:match("^%s*(%a)")
        if firstLetter then
            variantSuffix = firstLetter:upper()
        end
    end

    local languageSuffix = ""
    if NS.db.tradeChannelIncludeLanguageNumber ~= false then
        if type(languageAndNumber) ~= "string" then
            return nil
        end

        local language, channelNumber = languageAndNumber:match("^%s*(.-)%s+(%d+)%s*$")
        if not language or not channelNumber then
            return nil
        end

        local languageCode = TrimWhitespace(language):match("^(%a%a)")
        if not languageCode then
            return nil
        end

        languageSuffix = "-" .. languageCode:upper() .. channelNumber
    end

    return abbreviation .. variantSuffix .. languageSuffix
end

local function ShortenWorldChannelName(channelName)
    if type(channelName) ~= "string" or IsSecretValue(channelName) then
        return channelName
    end

    local channelIndex, label = channelName:match("^(%d+%.%s*)(.+)$")
    if not label then
        label = channelName
        channelIndex = ""
    end

    local channel, location = label:match("^%s*(.-)%s+%-%s+(.+)%s*$")
    if not channel then
        channel = label:match("^%s*(.-)%s*$")
    end

    -- Trade has language-specific channels, optionally with a parenthetical
    -- subtype such as "Services". Format these separately so the world-channel
    -- display does not repeat the verbose language name or retain the old ID.
    local tradeName = channel:match("^%s*(.-)%s*%((.-)%)%s*$")
    if tradeName or TrimWhitespace(channel):lower() == "trade" then
        local formattedTradeName = FormatTradeChannelName(channel, location)
        if formattedTradeName then
            return formattedTradeName
        end
    end

    local short = GetWorldChannelAbbreviation(channel)
    if not short or short == "" then
        return channelName
    end

    return channelIndex .. short .. (location and ("-" .. location) or "")
end

local function IsConfiguredWorldChannelName(channelName)
    if type(channelName) ~= "string" or IsSecretValue(channelName) then
        return false
    end

    local channel = channelName:match("^%s*(.-)%s+%-%s+.+$")
        or TrimWhitespace(channelName)
    local tradeName = channel:match("^%s*(.-)%s*%((.-)%)%s*$")

    if tradeName and TrimWhitespace(tradeName):lower() == "trade" then
        return GetWorldChannelAbbreviation("Trade") ~= nil
    end

    return GetWorldChannelAbbreviation(channel) ~= nil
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
    if IsSecretValue(channel) or IsSecretValue(channelName)
        or IsSecretValue(instanceID) or IsSecretValue(isCommunitiesChannel) then
        return
    end
    if not channel or not channelName or isCommunitiesChannel then return end

    local shortenedName
    if showChannelNumber then
        -- Include the punctuation and trailing space directly because the
        -- separate header suffix is hidden for short channel labels.
        shortenedName = "[" .. tostring(channel) .. "]: "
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
        elseif header.SetText then
            -- The channel label itself is bracketed; the joined-channel number
            -- is a separate prefix controlled by the option above.
            header:SetText("[" .. shortenedName .. "]: ")
        elseif header.SetFormattedText and type(CHAT_CHANNEL_SEND) == "string" then
            header:SetFormattedText(CHAT_CHANNEL_SEND, channel, shortenedName)
        end

        RefreshEditBoxHeaderLayout(editBox)
    end
end

local function HookWorldChannelHeader(editBox)
    if not editBox or editBox.fbcWorldChannelHeaderHooked or not hooksecurefunc then return end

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

local function FormatWorldChannelMessageText(messageText)
    -- Chat messages can be Secret Values during instance/chat lockdown.
    -- They must pass through unchanged; do not inspect or stringify them.
    if type(messageText) ~= "string" or IsSecretValue(messageText) or not NS.db then
        return messageText
    end

    local shortenWorldChannels = NS.db.shortenWorldChannels == true
    local showNumberPrefix = NS.db.worldChannelShowNumberPrefix == true
    if not shortenWorldChannels and not showNumberPrefix then
        return messageText
    end

    -- Blizzard has already resolved the original "N. Channel" metadata by
    -- this point. Only rewrite the visible channel hyperlink label, leaving
    -- the event arguments and community-channel resolution untouched.
    return (messageText:gsub(
        "(|Hchannel:channel:%d+|h)%[(%d+)%.%s*(.-)%](|h)",
        function(linkPrefix, channelNumber, channelName, linkSuffix)
            if not IsConfiguredWorldChannelName(channelName) then
                return nil
            end

            local displayName = channelName
            if shortenWorldChannels then
                displayName = ShortenWorldChannelName(displayName)
            end

            local bracketedDisplayName = "[" .. displayName .. "]"
            if showNumberPrefix then
                return linkPrefix .. "[" .. channelNumber .. "]: " .. bracketedDisplayName .. linkSuffix
            end

            return linkPrefix .. bracketedDisplayName .. linkSuffix
        end
    ))
end

local function HookWorldChannelMessageFormatting(chatFrame)
    if not chatFrame or chatFrame.fbcWorldChannelMessageFormattingHooked then
        return
    end

    local originalAddMessage = chatFrame.AddMessage
    if type(originalAddMessage) ~= "function" then
        return
    end

    -- Wrap the instance method so only the rendered channel hyperlink changes.
    -- All original MessageEventHandler arguments remain intact for Blizzard.
    chatFrame.AddMessage = function(self, messageText, ...)
        local displayText = FormatWorldChannelMessageText(messageText)
        return originalAddMessage(self, displayText, ...)
    end
    chatFrame.fbcWorldChannelMessageFormattingHooked = true
end

local function InstallWorldChannelMessageFormattingHooks()
    for index = 1, (NUM_CHAT_WINDOWS or 10) do
        HookWorldChannelMessageFormatting(_G["ChatFrame" .. index])
    end

    if FCF_IterateActiveChatWindows then
        FCF_IterateActiveChatWindows(function(frame)
            HookWorldChannelMessageFormatting(frame)
        end)
    end
end

function NS.InitChannelNames()
    InstallWorldChannelHeaderHooks()

    -- Legacy fallback: clients with the old global header updater.
    if hooksecurefunc and type(ChatEdit_UpdateHeader) == "function" then
        hooksecurefunc("ChatEdit_UpdateHeader", UpdateWorldChannelEditBoxHeader)
    end

    NS.ApplyChannelNames()
    InstallWorldChannelMessageFormattingHooks()

    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    watcher:RegisterEvent("UPDATE_CHAT_WINDOWS")
    watcher:SetScript("OnEvent", function()
        InstallWorldChannelHeaderHooks()
        InstallWorldChannelMessageFormattingHooks()
        NS.ApplyChannelNames()
    end)
end
