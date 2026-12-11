local _, NS = ...

local mentionEvents = {
    "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER",
    "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
    "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING",
    "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER",
}

local function EscapePattern(value)
    return (value:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"))
end

local function IsWordCharacter(character)
    return character ~= "" and character:match("[%w_]") ~= nil
end

local function ContainsToken(message, token)
    -- In instance chat lockdown, Blizzard can deliver the message as a
    -- Secret Value. The addon must not lowercase, index, or search that value.
    if (type(issecretvalue) == "function" and issecretvalue(message))
        or type(message) ~= "string" or not token or token == "" then
        return false
    end

    local lowerMessage = message:lower()
    local lowerToken = token:lower()
    local startAt = 1

    while true do
        local first, last = lowerMessage:find(lowerToken, startAt, true)
        if not first then return false end

        local before = first > 1 and lowerMessage:sub(first - 1, first - 1) or ""
        local after = last < #lowerMessage and lowerMessage:sub(last + 1, last + 1) or ""
        if not IsWordCharacter(before) and not IsWordCharacter(after) then
            return true
        end

        startAt = first + 1
    end
end

local function ContainsMention(message, playerName)
    if not playerName or playerName == "" then return false end
    return ContainsToken(message, "@" .. playerName)
end

local function ContainsBareName(message, playerName)
    if not playerName or playerName == "" then return false end
    return ContainsToken(message, playerName)
end

local function PlayMentionSound()
    local alerts = NS.db.mentionAlerts
    if alerts.sound and PlaySound then
        PlaySound(alerts.soundKit or 3081, alerts.soundChannel or "Master")
    end
end

local function FrameReceivesEvent(chatFrame, wantedEvent)
    if not chatFrame or not chatFrame.messageTypeList then return false end
    for _, group in ipairs(chatFrame.messageTypeList) do
        local events = ChatTypeGroup and ChatTypeGroup[group]
        if events then
            for _, event in pairs(events) do
                if event == wantedEvent then return true end
            end
        end
    end
    return false
end

local function FlashTab(chatFrame)
    if FCF_FlashTab then
        FCF_FlashTab(chatFrame)
    else
        local tab = _G[chatFrame:GetName() .. "Tab"]
        if tab and tab.Flash then tab.Flash:Show() end
    end
end

local function FlashConfiguredTabs(event)
    if not NS.db.mentionAlerts.flashTabs then return end
    for index = 1, (NUM_CHAT_WINDOWS or 10) do
        local frame = _G["ChatFrame" .. index]
        if FrameReceivesEvent(frame, event) then FlashTab(frame) end
    end
end

local function HandleChatEvent(_, event, message)
    if not NS.db or not NS.db.mentionAlerts.enabled or not NS.IsMentionChannel(event) then return end
    if type(issecretvalue) == "function" and issecretvalue(message) then
        return
    end
    local playerName = NS.GetPlayerName()
    local alerts = NS.db.mentionAlerts
    local mentioned = ContainsMention(message, playerName)
        or (alerts.alertOnBareName and ContainsBareName(message, playerName))

    if mentioned then
        PlayMentionSound()
        FlashConfiguredTabs(event)
    end
end

local function GetMentionQuery(editBox)
    local text = editBox:GetText() or ""
    local cursor = editBox.GetUTF8CursorPosition and editBox:GetUTF8CursorPosition() or #text
    local startAt, _, token = text:sub(1, cursor):find("@([%w_%-]*)$")
    if not startAt then return nil end
    return startAt, token
end

local function GetMentionResults(text, count, cursorPosition, allowFullMatch)
    local playerName = NS.GetPlayerName()
    local results = {}
    if not NS.db or not NS.db.mentionAutocomplete or not playerName or not text then return results end

    local query = text:gsub("^@", "")
    local priority = Enum and Enum.AutoCompletePriority and Enum.AutoCompletePriority.InGroup or 1
    if query == "" or playerName:lower():find("^" .. EscapePattern(query):lower()) then
        results[#results + 1] = { name = playerName, priority = priority }
    end

    -- Forever 1.60.1 expects numeric autocomplete flag masks. Request all
    -- supported entry categories (guild, group, friends, online, etc.).
    if query ~= "" and C_AutoComplete and C_AutoComplete.GetAutoCompleteResults then
        local includeFlags = _G.AUTOCOMPLETE_FLAG_ALL or 0xFFFFFFFF
        local excludeFlags = _G.AUTOCOMPLETE_FLAG_NONE or 0
        local nativeCursorPosition = tonumber(cursorPosition) or #query

        -- The provider receives "@Name", but the native API receives "Name".
        -- Adjust the cursor position to account for the removed @ prefix.
        if text:sub(1, 1) == "@" then
            nativeCursorPosition = nativeCursorPosition - 1
        end
        nativeCursorPosition = math.max(1, math.min(#query, nativeCursorPosition))

        local native = C_AutoComplete.GetAutoCompleteResults(
            query, count or 8, nativeCursorPosition, allowFullMatch == true,
            includeFlags, excludeFlags
        ) or {}
        for _, result in ipairs(native) do
            if result and result.name and result.name:lower():find("^" .. EscapePattern(query):lower()) then
                local duplicate = false
                for _, current in ipairs(results) do
                    if current.name:lower() == result.name:lower() then duplicate = true; break end
                end
                if not duplicate then results[#results + 1] = result end
            end
        end
    end
    return results
end

local function ClearMentionAutocomplete(editBox)
    if not editBox or not editBox.fbcMentionAutocomplete then return end

    editBox.fbcMentionAutocomplete = nil
    editBox.fbcMentionStart = nil
    AutoCompleteEditBox_SetAutoCompleteSource(editBox, nil)
    if AutoComplete_HideIfAttachedTo then
        AutoComplete_HideIfAttachedTo(editBox)
    end
end

local function UpdateMentionAutocomplete(editBox)
    if not editBox then return end
    if not NS.db or not NS.db.mentionAutocomplete then
        ClearMentionAutocomplete(editBox)
        return
    end
    if not editBox:IsShown() then return end

    local startAt, token = GetMentionQuery(editBox)
    if not startAt then
        ClearMentionAutocomplete(editBox)
        return
    end

    editBox.fbcMentionAutocomplete = true
    editBox.fbcMentionStart = startAt
    AutoCompleteEditBox_SetAutoCompleteSource(editBox, GetMentionResults)
    editBox.autoCompleteContext = "none"
    editBox.autoCompleteXOffset = 35
    local query = "@" .. token
    AutoComplete_Update(editBox, query, #query)
end

local function InstallMentionAutocomplete(editBox)
    if not editBox or editBox.fbcMentionHooks then return end
    editBox.fbcMentionHooks = true

    local previousCallback = editBox.customAutoCompleteFunction
    AutoCompleteEditBox_SetCustomAutoCompleteFunction(editBox, function(self, fullText, nameInfo, ambiguatedName)
        if NS.db and NS.db.mentionAutocomplete
            and self.fbcMentionAutocomplete and self.fbcMentionStart and nameInfo and nameInfo.name then
            local currentText = self:GetText() or ""
            local cursor = self.GetUTF8CursorPosition and self:GetUTF8CursorPosition() or #currentText
            local suffix = currentText:sub(cursor + 1)
            local insertName = ambiguatedName or nameInfo.name
            local replaced = currentText:sub(1, self.fbcMentionStart - 1) .. "@" .. insertName .. " " .. suffix
            self:SetText(replaced)
            self:SetCursorPosition(#replaced - #suffix)
            self.fbcMentionAutocomplete = nil
            AutoCompleteEditBox_SetAutoCompleteSource(self, nil)
            return true
        end
        if previousCallback then return previousCallback(self, fullText, nameInfo, ambiguatedName) end
        return false
    end)

    -- These are frame scripts, not EditBox methods. Hook the script handlers
    -- so the mention source is refreshed after Blizzard's own text-change logic.
    editBox:HookScript("OnTextChanged", function(self, userInput)
        if userInput then UpdateMentionAutocomplete(self) end
    end)
    editBox:HookScript("OnEditFocusLost", function(self)
        ClearMentionAutocomplete(self)
    end)
end

local function ForEachEditBox(callback)
    for index = 1, (NUM_CHAT_WINDOWS or 10) do
        local frame = _G["ChatFrame" .. index]
        if frame and frame.editBox then callback(frame.editBox) end
    end
    if FCF_IterateActiveChatWindows then
        FCF_IterateActiveChatWindows(function(frame)
            if frame and frame.editBox then callback(frame.editBox) end
        end)
    end
end

function NS.ApplyMentionAutocomplete()
    ForEachEditBox(function(editBox)
        if NS.db and NS.db.mentionAutocomplete then
            UpdateMentionAutocomplete(editBox)
        else
            ClearMentionAutocomplete(editBox)
        end
    end)
end

local function InstallAllEditBoxes()
    ForEachEditBox(InstallMentionAutocomplete)
end

function NS.InitMentions()
    local eventFrame = CreateFrame("Frame")
    for _, event in ipairs(mentionEvents) do eventFrame:RegisterEvent(event) end
    eventFrame:SetScript("OnEvent", HandleChatEvent)

    local installer = CreateFrame("Frame")
    installer:RegisterEvent("PLAYER_LOGIN")
    installer:RegisterEvent("UPDATE_CHAT_WINDOWS")
    installer:SetScript("OnEvent", InstallAllEditBoxes)
    InstallAllEditBoxes()
end
