local _, NS = ...

local function ApplyEditBoxPosition(chatFrame)
    if not chatFrame or not chatFrame.editBox then
        return
    end

    local editBox = chatFrame.editBox
    if NS.db.editBoxOnTop then
        editBox:ClearAllPoints()
        editBox:SetPoint("BOTTOMLEFT", chatFrame, "TOPLEFT", 0, 4)
        editBox:SetPoint("BOTTOMRIGHT", chatFrame, "TOPRIGHT", 0, 4)
    elseif chatFrame.UpdateEditBoxPosition then
        chatFrame:UpdateEditBoxPosition()
    else
        editBox:ClearAllPoints()
        editBox:SetPoint("TOPLEFT", chatFrame, "BOTTOMLEFT", 0, -4)
        editBox:SetPoint("TOPRIGHT", chatFrame, "BOTTOMRIGHT", 0, -4)
    end
end

function NS.ApplyEditBoxPosition()
    if FCF_IterateActiveChatWindows then
        FCF_IterateActiveChatWindows(function(chatFrame)
            ApplyEditBoxPosition(chatFrame)
        end)
    else
        for index = 1, (NUM_CHAT_WINDOWS or 10) do
            ApplyEditBoxPosition(_G["ChatFrame" .. index])
        end
    end
end

function NS.InitChatLayout()
    NS.ApplyEditBoxPosition()
    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("UPDATE_CHAT_WINDOWS")
    watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    watcher:SetScript("OnEvent", NS.ApplyEditBoxPosition)
end
