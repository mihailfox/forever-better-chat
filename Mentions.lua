local _, NS = ...

local mentionEvents = {
    "CHAT_MSG_PARTY",
    "CHAT_MSG_PARTY_LEADER",
    "CHAT_MSG_INSTANCE_CHAT",
    "CHAT_MSG_INSTANCE_CHAT_LEADER",
    "CHAT_MSG_RAID",
    "CHAT_MSG_RAID_LEADER",
    "CHAT_MSG_RAID_WARNING",
    "CHAT_MSG_GUILD",
    "CHAT_MSG_OFFICER",
}

local function EscapePattern(value)
    return (value:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"))
end

local function ContainsMention(message, playerName)
    if type(message) ~= "string" or not playerName or playerName == "" then
        return false
    end
    local pattern = "@" .. EscapePattern(playerName) .. "([^%w_]|$)"
    return message:lower():find(pattern:lower()) ~= nil
end

local function PlayMentionSound()
    local alerts = NS.db.mentionAlerts
    if alerts.sound and PlaySound then
        PlaySound(alerts.soundKit or 3081, "Master")
    end
end

local function FlashTab(chatFrame)
    if FCF_FlashTab then
        FCF_FlashTab(chatFrame)
        return
    end
    local tab = _G[chatFrame:GetName() .. "Tab"]
    if tab and tab.Flash then
        tab.Flash:Show()
    end
end

local function FrameReceivesEvent(chatFrame, wantedEvent)
    if not chatFrame or not chatFrame.messageTypeList then
        return false
    end
    for _, group in ipairs(chatFrame.messageTypeList) do
        local events = ChatTypeGroup and ChatTypeGroup[group]
        if events then
            for _, event in pairs(events) do
                if event == wantedEvent then
                    return true
                end
            end
        end
    end
    return false
end

local function FlashConfiguredTabs(event)
    if not NS.db.mentionAlerts.flashTabs then
        return
    end

    for index = 1, (NUM_CHAT_WINDOWS or 10) do
        local chatFrame = _G["ChatFrame" .. index]
        if FrameReceivesEvent(chatFrame, event) then
            FlashTab(chatFrame)
        end
    end
end

local function HandleChatEvent(_, event, message)
    if not NS.db or not NS.db.mentionAlerts.enabled or not NS.IsMentionChannel(event) then
        return
    end
    if ContainsMention(message, NS.GetPlayerName()) then
        PlayMentionSound()
        FlashConfiguredTabs(event)
    end
end

local function GetMentionQuery(editBox)
    local text = editBox:GetText() or ""
    local cursor = editBox.GetUTF8CursorPosition and editBox:GetUTF8CursorPosition() or #text
    local beforeCursor = text:sub(1, cursor)
    local startAt, endAt, token = beforeCursor:find("@([%w_%-]*)$")
    if not startAt then
        return nil
    end
    return startAt, endAt, token, cursor
end

local function GetMentionResults(text, count, cursorPosition, allowFullMatch)
    local playerName = NS.GetPlayerName()
    local results = {}
    if not playerName or not text then
        return results
    end

    local query = text:gsub("^@", "")
    local playerPriority = Enum and Enum.AutoCompletePriority and Enum.AutoCompletePriority.InGroup or 1
    if query == "" or playerName:lower():find("^" .. EscapePattern(query):lower()) then
        results[#results + 1] = { name = playerName, priority = playerPriority }
    end

    if query ~= "" and C_AutoComplete and C_AutoComplete.GetAutoCompleteResults then
        local allCharacters = AUTOCOMPLETE_LIST and AUTOCOMPLETE_LIST.ALL_CHARS
        local native = C_AutoComplete.GetAutoCompleteResults(
            query,
            count or 8,
            cursorPosition or #query,
            allowFullMatch == true,
            allCharacters and allCharacters.include,
            allCharacters and allCharacters.exclude
        ) or {}

        for _, result in ipairs(native) do
            if result and result.name and result.name:lower():find("^" .. EscapePattern(query):lower()) then
                local duplicate = false
                for _, existing in ipairs(results) do
                    if existing.name:lower() == result.name:lower() then
                        duplicate = true
                        break
                    end
                end
                if not duplicate then
                    results[#results + 1] = result
                end
            end
        end
    end
    return results
end

local function UpdateMentionAutocomplete(editBox)
    if not editBox or not editBox:IsShown() then
        return
    end

    local startAt, _, token = GetMentionQuery(editBox)
    if not startAt then
        if editBox.fbcMentionAutocomplete then
            editBox.fbcMentionAutocomplete = nil
            AutoCompleteEditBox_SetAutoCompleteSource(editBox, nil)
            AutoComplete_HideIfAttachedTo(editBox)
        end
        return
    end

    editBox.fbcMentionAutocomplete = true
    editBox.fbcMentionStart = startAt
    AutoCompleteEditBox_SetAutoCompleteSource(editBox, GetMentionResults)
    editBox.autoCompleteContext = "none"
    editBox.autoCompleteXOffset = 35
    local queryText = "@" .. token
    AutoComplete_Update(editBox, queryText, #queryText)
end

local function ReplaceMentionWithSelection(editBox, fullText, nameInfo, ambiguatedName)
    if not editBox.fbcMentionAutocomplete or not editBox.fbcMentionStart then
        return false
    end

    local text = editBox:GetText() or ""
    local startAt = editBox.fbcMentionStart
    local cursor = editBox.GetUTF8CursorPosition and editBox:GetUTF8CursorPosition() or #text
    local suffix = text:sub(cursor + 1)
    local selectedName = ambiguatedName
    local newText = text:sub(1, startAt - 1) .. "@" .. selectedName .. suffix
    editBox:SetText(newText)
    editBox:SetCursorPosition(#newText - #suffix)
    editBox.fbcMentionAutocomplete = nil
    AutoCompleteEditBox_SetAutoCompleteSource(editBox, nil)
    return true
end

local function InstallMentionAutocomplete(editBox)
    if not editBox or editBox.fbcMentionHooks then
        return
    end
    editBox.fbcMentionHooks = true
    hooksecurefunc(editBox, "OnTextChanged", function(self, userInput)
        if userInput then
            UpdateMentionAutocomplete(self)
        end
    end)
    hooksecurefunc(editBox, "OnEditFocusLost", function(self)
        self.fbcMentionAutocomplete = nil
        AutoCompleteEditBox_SetAutoCompleteSource(self, nil)
    end)
end

local function InstallAllEditBoxes()
    if FCF_IterateActiveChatWindows then
        FCF_IterateActiveChatWindows(function(chatFrame)
            if chatFrame and chatFrame.editBox then
                InstallMentionAutocomplete(chatFrame.editBox)
            end
        end)
    end
    for index = 1, (NUM_CHAT_WINDOWS or 10) do
        local chatFrame = _G["ChatFrame" .. index]
        if chatFrame and chatFrame.editBox then
            InstallMentionAutocomplete(chatFrame.editBox)
        end
    end
end

function NS.InitMentions()
    local eventFrame = CreateFrame("Frame")
    for _, event in ipairs(mentionEvents) do
        eventFrame:RegisterEvent(event)
    end
    eventFrame:SetScript("OnEvent", HandleChatEvent)

    local installer = CreateFrame("Frame")
    installer:RegisterEvent("PLAYER_LOGIN")
    installer:RegisterEvent("UPDATE_CHAT_WINDOWS")
    installer:SetScript("OnEvent", InstallAllEditBoxes)
    InstallAllEditBoxes()

    -- Hook the Blizzard selection callback so the chosen autocomplete result
    -- replaces only the @token instead of replacing all text in the edit box.
    if AutoCompleteButton_OnClick and not NS.autoCompleteClickHook then
        NS.autoCompleteClickHook = true
        hooksecurefunc("AutoCompleteButton_OnClick", function(button)
            local autoComplete = button:GetParent()
            local editBox = autoComplete and autoComplete.parent
            if not editBox or not editBox.fbcMentionAutocomplete then
                return
            end
            local selected = button.nameInfo and button.nameInfo.name
            if selected then
                ReplaceMentionWithSelection(editBox, nil, button.nameInfo, Ambiguate and Ambiguate(selected, "none") or selected)
            end
        end)
    end
end
