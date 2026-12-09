local _, NS = ...

local function ApplyEditBoxPosition(chatFrame)
    local editBox = chatFrame and chatFrame.editBox
    if not editBox then return end

    if NS.db.editBoxOnTop then
        editBox:ClearAllPoints()
        editBox:SetPoint("BOTTOMLEFT", chatFrame, "TOPLEFT", 0, 4)
        editBox:SetPoint("BOTTOMRIGHT", chatFrame, "TOPRIGHT", 0, 4)
        return
    end

    -- Let the client restore its own stock anchors. On this WoW Forever
    -- client, GetPoint() returns an anchor-info table rather than the
    -- five-value tuple expected by the retail-style API, so unpacking it
    -- into SetPoint() is invalid.
    if chatFrame.UpdateEditBoxPosition then
        chatFrame:UpdateEditBoxPosition()
    else
        editBox:ClearAllPoints()
        editBox:SetPoint("TOPLEFT", chatFrame, "BOTTOMLEFT", 0, -4)
        editBox:SetPoint("TOPRIGHT", chatFrame, "BOTTOMRIGHT", 0, -4)
    end
end

function NS.ApplyEditBoxPosition()
    for index = 1, (NUM_CHAT_WINDOWS or 10) do
        ApplyEditBoxPosition(_G["ChatFrame" .. index])
    end
    if FCF_IterateActiveChatWindows then
        FCF_IterateActiveChatWindows(function(chatFrame)
            ApplyEditBoxPosition(chatFrame)
        end)
    end
end

function NS.InitChatLayout()
    NS.ApplyEditBoxPosition()
    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("UPDATE_CHAT_WINDOWS")
    watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    watcher:SetScript("OnEvent", NS.ApplyEditBoxPosition)
end
