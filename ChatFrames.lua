local _, NS = ...

local headerUpdaters, focusUpdaters = {}, {}
local headerByKey, focusByKey = {}, {}
local legacyHeaderHookInstalled, legacyFocusHookInstalled = false, false

local function RegisterUpdater(list, byKey, key, priority, callback)
    if type(key) ~= "string" or type(callback) ~= "function" then return end
    local entry = byKey[key]
    if entry then
        entry.priority = tonumber(priority) or entry.priority
        entry.callback = callback
    else
        entry = { key = key, priority = tonumber(priority) or 100, callback = callback }
        byKey[key] = entry
        list[#list + 1] = entry
    end
    table.sort(list, function(a, b)
        if a.priority == b.priority then return a.key < b.key end
        return a.priority < b.priority
    end)
end

local function RunUpdaters(list, editBox, ...)
    for _, entry in ipairs(list) do entry.callback(editBox, ...) end
end

function NS.RegisterEditBoxHeaderUpdater(key, priority, callback)
    RegisterUpdater(headerUpdaters, headerByKey, key, priority, callback)
end

function NS.RegisterEditBoxFocusUpdater(key, priority, callback)
    RegisterUpdater(focusUpdaters, focusByKey, key, priority, callback)
end

local function InstallLegacyHeaderHook()
    if legacyHeaderHookInstalled or not hooksecurefunc or type(ChatEdit_UpdateHeader) ~= "function" then return end
    hooksecurefunc("ChatEdit_UpdateHeader", function(editBox, ...)
        if editBox and not editBox.fbcSharedHeaderHooked then RunUpdaters(headerUpdaters, editBox, ...) end
    end)
    legacyHeaderHookInstalled = true
end

local function InstallLegacyFocusHook()
    if legacyFocusHookInstalled or not hooksecurefunc or type(ChatEdit_ActivateChat) ~= "function" then return end
    hooksecurefunc("ChatEdit_ActivateChat", function(editBox, ...)
        if editBox and not editBox.fbcSharedFocusHooked then RunUpdaters(focusUpdaters, editBox, ...) end
    end)
    legacyFocusHookInstalled = true
end

function NS.InstallEditBoxHooks(editBox)
    if not editBox or not hooksecurefunc then return end

    if not editBox.fbcSharedHeaderHooked then
        if type(editBox.UpdateHeader) == "function" then
            hooksecurefunc(editBox, "UpdateHeader", function(self, ...)
                RunUpdaters(headerUpdaters, self, ...)
            end)
            editBox.fbcSharedHeaderHooked = true
        else
            InstallLegacyHeaderHook()
        end
    end

    if not editBox.fbcSharedFocusHooked then
        if type(editBox.OnEditFocusGained) == "function" then
            hooksecurefunc(editBox, "OnEditFocusGained", function(self, ...)
                RunUpdaters(focusUpdaters, self, ...)
            end)
            editBox.fbcSharedFocusHooked = true
        else
            InstallLegacyFocusHook()
        end
    end
end

function NS.ForEachChatFrame(callback)
    if type(callback) ~= "function" then return end
    local visited = {}
    local function Visit(frame)
        if not frame or visited[frame] then return end
        visited[frame] = true
        callback(frame)
    end
    for index = 1, (NUM_CHAT_WINDOWS or 10) do Visit(_G["ChatFrame" .. index]) end
    if FCF_IterateActiveChatWindows then FCF_IterateActiveChatWindows(Visit) end
end

function NS.ForEachEditBox(callback)
    if type(callback) ~= "function" then return end
    NS.ForEachChatFrame(function(chatFrame)
        local editBox = chatFrame.editBox
        if editBox then
            NS.InstallEditBoxHooks(editBox)
            callback(editBox, chatFrame)
        end
    end)
end


-- Return true when a chat frame subscribes to an event through one of its
-- configured message groups. An optional group narrows the lookup.
function NS.ChatFrameReceivesEvent(chatFrame, wantedEvent, onlyGroup)
    if not chatFrame or not chatFrame.messageTypeList then return false end

    for _, group in ipairs(chatFrame.messageTypeList) do
        if not onlyGroup or group == onlyGroup then
            local events = ChatTypeGroup and ChatTypeGroup[group]
            if events then
                for _, event in pairs(events) do
                    if event == wantedEvent then return true end
                end
            end
        end
    end

    return false
end

-- Keep tab flashing in one place so mention alerts and new-message alerts
-- use the same Blizzard behavior.
function NS.FlashChatTab(chatFrame)
    if not chatFrame then return end

    if FCF_FlashTab then
        FCF_FlashTab(chatFrame)
        return
    end

    local frameName = chatFrame.GetName and chatFrame:GetName()
    local tab = frameName and _G[frameName .. "Tab"]
    if tab and tab.Flash then
        tab.Flash:Show()
    end
end
