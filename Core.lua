local ADDON_NAME, NS = ...

NS.ADDON_NAME = ADDON_NAME
NS.VERSION = "0.1.0"

local defaults = {
    editBoxOnTop = false,
    editBoxAnchor = "CHAT_BOTTOM",
    editBoxVerticalOffset = 4,
    editBoxCenterXOffset = 0,
    editBoxCenterYOffset = 0,
    editBoxHeight = 32,
    editBoxFontSize = 14,
    editBoxHeaderFontSize = 14,
    editBoxShowChannelNumber = false,
    shortenChannels = true,
    shortenWorldChannels = true,
    worldChannelShowNumberPrefix = true,
    mentionAutocomplete = true,
    messagePreview = {
        enabled = true,
        maxMessages = 3,
        chatTypes = {
            WHISPER = true,
            PARTY = true,
            INSTANCE_CHAT = true,
            RAID = true,
            RAID_WARNING = true,
            GUILD = true,
            OFFICER = true,
            SAY = false,
            YELL = false,
            EMOTE = false,
            BATTLEGROUND = false,
        },
        channels = {},
    },
    notificationsEnabled = true,
    minimapButtonAngle = 220,
    chatTabNotifications = {},
    worldChannelNames = {
        General = "Gen",
        Trade = "Tr",
        LocalDefense = "LD",
        LookingForGroup = "LFG",
        WorldDefense = "WD",
    },
    tradeChannelIncludeVariant = true,
    tradeChannelIncludeLanguageNumber = true,
    mentionAlerts = {
        enabled = true,
        sound = true,
        flashTabs = true,
        alertOnBareName = true,
        alertChannels = {
            PARTY = true,
            INSTANCE = true,
            RAID = true,
            GUILD = true,
        },
        soundKit = 3081,
        soundChannel = "Master",
        tabNotifications = {},
    },
    shortNames = {
        SAY = "S",
        YELL = "Y",
        PARTY = "P",
        PARTY_LEADER = "PL",
        INSTANCE_CHAT = "I",
        INSTANCE_CHAT_LEADER = "IL",
        RAID = "R",
        RAID_LEADER = "RL",
        RAID_WARNING = "RW",
        GUILD = "G",
        OFFICER = "O",
        WHISPER = "W",
        WHISPER_INFORM = "W",
    },
}

local function CopyDefaults(source, target)
    for key, value in pairs(source) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then
                target[key] = {}
            end
            CopyDefaults(value, target[key])
        elseif target[key] == nil then
            target[key] = value
        end
    end
end

local function SnapSliderValue(value, minimum, maximum, step)
    local numeric = tonumber(value) or minimum
    numeric = minimum + math.floor(((numeric - minimum) / step) + 0.5) * step
    return math.max(minimum, math.min(maximum, numeric))
end

function NS.Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff66ccff[Forever Better Chat]|r " .. tostring(message))
end

function NS.GetPlayerName()
    local name = UnitName("player")
    if not name or name == "" then
        return nil
    end
    return name
end

NS.EVENT_TO_CHANNEL = {
    CHAT_MSG_PARTY = "PARTY",
    CHAT_MSG_PARTY_LEADER = "PARTY",
    CHAT_MSG_INSTANCE_CHAT = "INSTANCE",
    CHAT_MSG_INSTANCE_CHAT_LEADER = "INSTANCE",
    CHAT_MSG_RAID = "RAID",
    CHAT_MSG_RAID_LEADER = "RAID",
    CHAT_MSG_RAID_WARNING = "RAID",
    CHAT_MSG_GUILD = "GUILD",
    CHAT_MSG_OFFICER = "GUILD",
}

function NS.IsMentionChannel(event)
    local channels = NS.db and NS.db.mentionAlerts and NS.db.mentionAlerts.alertChannels
    local channel = NS.EVENT_TO_CHANNEL[event]
    return channel ~= nil and channels and channels[channel] == true
end

local init = CreateFrame("Frame")
init:RegisterEvent("ADDON_LOADED")
init:SetScript("OnEvent", function(_, event, loadedName)
    if event ~= "ADDON_LOADED" or loadedName ~= ADDON_NAME then
        return
    end

    ForeverBetterChatDB = ForeverBetterChatDB or {}
    local savedAnchorMode = ForeverBetterChatDB.editBoxAnchor
    CopyDefaults(defaults, ForeverBetterChatDB)

    local validAnchorModes = {
        CHAT_BOTTOM = true,
        CHAT_TOP = true,
        SCREEN_CENTER = true,
    }
    if not validAnchorModes[savedAnchorMode] then
        -- Migrate the original checkbox setting without changing existing layouts.
        savedAnchorMode = ForeverBetterChatDB.editBoxOnTop and "CHAT_TOP" or "CHAT_BOTTOM"
    end
    ForeverBetterChatDB.editBoxAnchor = savedAnchorMode
    ForeverBetterChatDB.editBoxOnTop = savedAnchorMode == "CHAT_TOP"

    ForeverBetterChatDB.editBoxVerticalOffset = SnapSliderValue(ForeverBetterChatDB.editBoxVerticalOffset, 0, 100, 1)
    ForeverBetterChatDB.editBoxCenterXOffset = SnapSliderValue(ForeverBetterChatDB.editBoxCenterXOffset, -800, 800, 5)
    ForeverBetterChatDB.editBoxCenterYOffset = SnapSliderValue(ForeverBetterChatDB.editBoxCenterYOffset, -500, 500, 5)
    ForeverBetterChatDB.editBoxHeight = SnapSliderValue(ForeverBetterChatDB.editBoxHeight, 32, 60, 2)
    ForeverBetterChatDB.editBoxFontSize = SnapSliderValue(ForeverBetterChatDB.editBoxFontSize, 14, 44, 2)
    ForeverBetterChatDB.editBoxHeaderFontSize = SnapSliderValue(ForeverBetterChatDB.editBoxHeaderFontSize, 10, 44, 2)
    ForeverBetterChatDB.messagePreview.maxMessages = SnapSliderValue(
        ForeverBetterChatDB.messagePreview.maxMessages, 0, 5, 1
    )

    -- Upgrade values that were supplied by the previous addon defaults.
    -- Preserve any different value in case the user has customized it.
    local previousLeaderLabels = {
        PARTY_LEADER = "P",
        INSTANCE_CHAT_LEADER = "I",
        RAID_LEADER = "R",
    }
    for key, previousValue in pairs(previousLeaderLabels) do
        if ForeverBetterChatDB.shortNames[key] == previousValue then
            ForeverBetterChatDB.shortNames[key] = defaults.shortNames[key]
        end
    end

    NS.db = ForeverBetterChatDB

    if NS.InitChatLayout then NS.InitChatLayout() end
    if NS.InitChatPreview then NS.InitChatPreview() end
    if NS.InitChannelNames then NS.InitChannelNames() end
    if NS.InitChatNotifications then NS.InitChatNotifications() end
    if NS.InitMentions then NS.InitMentions() end
    if NS.InitOptions then NS.InitOptions() end
    if NS.InitMinimapButton then NS.InitMinimapButton() end

    SLASH_FOREVERBETTERCHAT1 = "/fbc"
    SlashCmdList["FOREVERBETTERCHAT"] = function()
        if NS.OpenOptions then
            NS.OpenOptions()
        end
    end
end)
