local _, NS = ...

local shortNameKeyByEvent = {
    CHAT_MSG_SAY = "SAY",
    CHAT_MSG_YELL = "YELL",
    CHAT_MSG_PARTY = "PARTY",
    CHAT_MSG_PARTY_LEADER = "PARTY_LEADER",
    CHAT_MSG_INSTANCE_CHAT = "INSTANCE_CHAT",
    CHAT_MSG_INSTANCE_CHAT_LEADER = "INSTANCE_CHAT_LEADER",
    CHAT_MSG_RAID = "RAID",
    CHAT_MSG_RAID_LEADER = "RAID_LEADER",
    CHAT_MSG_RAID_WARNING = "RAID_WARNING",
    CHAT_MSG_GUILD = "GUILD",
    CHAT_MSG_OFFICER = "OFFICER",
    CHAT_MSG_WHISPER = "WHISPER",
    CHAT_MSG_WHISPER_INFORM = "WHISPER_INFORM",
}

local function ReplaceStandardChannelHeader(message, short)
    local updated, count = message:gsub("^(%s*%[)[^%]]+(%])", function(open, close)
        return open .. short .. close
    end, 1)
    return updated, count
end

local function ShortenWorldChannelHeader(message)
    local function ReplaceHeader(open, index, channelLabel, close)
        local channelName, location = channelLabel:match("^%s*(.-)%s+%-%s+(.+)%s*$")
        if not channelName then
            channelName = channelLabel:match("^%s*(.-)%s*$")
        end

        local short = NS.db.worldChannelNames and NS.db.worldChannelNames[channelName]
        if not short or short == "" then
            return open .. index .. channelLabel .. close
        end

        local locationSuffix = location and ("-" .. location) or ""
        return open .. index .. short .. locationSuffix .. close
    end

    local updated, count = message:gsub(
        "^(%s*%[)(%d+%.%s*)([^%]]+)(%])",
        ReplaceHeader,
        1
    )
    if count == 0 then
        updated, count = message:gsub(
            "^(%s*%[)([^%]]+)(%])",
            function(open, channelLabel, close)
                return ReplaceHeader(open, "", channelLabel, close)
            end,
            1
        )
    end
    return updated, count
end

local function Filter(_, event, message, ...)
    if not NS.db or type(message) ~= "string" then
        return false
    end

    if NS.db.shortenChannels then
        local shortNameKey = shortNameKeyByEvent[event]
        local short = shortNameKey and NS.db.shortNames and NS.db.shortNames[shortNameKey]
        if short and short ~= "" then
            local updated, count = ReplaceStandardChannelHeader(message, short)
            if count > 0 then
                return false, updated, ...
            end
        end
    end

    if event == "CHAT_MSG_CHANNEL" and NS.db.shortenWorldChannels then
        local updated, count = ShortenWorldChannelHeader(message)
        if count > 0 then
            return false, updated, ...
        end
    end

    return false
end

function NS.InitChannelNames()
    if not ChatFrame_AddMessageEventFilter then
        NS.Print("Channel shortening is unavailable on this client build.")
        return
    end

    for event in pairs(shortNameKeyByEvent) do
        ChatFrame_AddMessageEventFilter(event, Filter)
    end
    ChatFrame_AddMessageEventFilter("CHAT_MSG_CHANNEL", Filter)
end
