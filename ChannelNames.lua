local _, NS = ...

local shortNameByEvent = {
    CHAT_MSG_SAY = "S",
    CHAT_MSG_YELL = "Y",
    CHAT_MSG_PARTY = "P",
    CHAT_MSG_PARTY_LEADER = "P",
    CHAT_MSG_INSTANCE_CHAT = "I",
    CHAT_MSG_INSTANCE_CHAT_LEADER = "I",
    CHAT_MSG_RAID = "R",
    CHAT_MSG_RAID_LEADER = "R",
    CHAT_MSG_RAID_WARNING = "RW",
    CHAT_MSG_GUILD = "G",
    CHAT_MSG_OFFICER = "O",
    CHAT_MSG_WHISPER = "W",
    CHAT_MSG_WHISPER_INFORM = "W",
}

local function Filter(_, event, message, ...)
    if not NS.db or not NS.db.shortenChannels then
        return false
    end

    local short = shortNameByEvent[event]
    if not short or type(message) ~= "string" then
        return false
    end

    -- Shorten the localized leading channel label, preserving sender and body.
    local updated, count = message:gsub("^(%s*%[)[^%]]+(%])", "%1" .. short .. "%2", 1)
    if count > 0 then
        return false, updated, ...
    end
    return false
end

function NS.InitChannelNames()
    if not ChatFrame_AddMessageEventFilter then
        NS.Print("Channel shortening is unavailable on this client build.")
        return
    end
    for event in pairs(shortNameByEvent) do
        ChatFrame_AddMessageEventFilter(event, Filter)
    end
end
