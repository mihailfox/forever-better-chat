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

local originalFormatStrings = {}

local function ReplaceFormatLabel(format, short)
    local updated, count = format:gsub("(%[)[^%]]*(%])", function(open, close)
        return open .. short .. close
    end, 1)
    return updated, count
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
    NS.ApplyChannelNames()

    if not ChatFrame_AddMessageEventFilter then
        NS.Print("Channel shortening is unavailable on this client build.")
        return
    end

    ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL", Filter)

    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    watcher:RegisterEvent("UPDATE_CHAT_WINDOWS")
    watcher:SetScript("OnEvent", NS.ApplyChannelNames)
end
