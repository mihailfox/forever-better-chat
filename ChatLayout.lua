local _, NS = ...

local function ApplyEditBoxAppearance(editBox)
    local height = tonumber(NS.db.editBoxHeight) or 32
    local fontSize = tonumber(NS.db.editBoxFontSize) or 14

    if editBox.SetHeight then
        editBox:SetHeight(height)
    end

    if editBox.GetFont and editBox.SetFont then
        local fontFile, _, fontFlags = editBox:GetFont()
        if fontFile then
            editBox:SetFont(fontFile, fontSize, fontFlags)
        end
    end
end

local function ApplyEditBoxPosition(chatFrame)
    local editBox = chatFrame and chatFrame.editBox
    if not editBox then return end

    if NS.db.editBoxOnTop then
        local tab = chatFrame.GetName and _G[chatFrame:GetName() .. "Tab"]
        local tabHeight = 0
        if tab and (not tab.IsShown or tab:IsShown()) and tab.GetHeight then
            tabHeight = tab:GetHeight() or 0
        end

        local verticalOffset = tonumber(NS.db.editBoxVerticalOffset) or 4
        editBox:ClearAllPoints()
        -- Chat tabs sit immediately above the chat frame. Raising the edit
        -- box by the tab height places its lower edge above the tab row.
        editBox:SetPoint("BOTTOMLEFT", chatFrame, "TOPLEFT", 0, tabHeight + verticalOffset)
        editBox:SetPoint("BOTTOMRIGHT", chatFrame, "TOPRIGHT", 0, tabHeight + verticalOffset)
    elseif chatFrame.UpdateEditBoxPosition then
        -- Restore the client's own stock anchors. WoW Forever returns anchor
        -- information as a table from GetPoint(), not the retail five-value tuple.
        chatFrame:UpdateEditBoxPosition()
    else
        editBox:ClearAllPoints()
        editBox:SetPoint("TOPLEFT", chatFrame, "BOTTOMLEFT", 0, -4)
        editBox:SetPoint("TOPRIGHT", chatFrame, "BOTTOMRIGHT", 0, -4)
    end

    ApplyEditBoxAppearance(editBox)
end

function NS.ApplyEditBoxAppearance()
    for index = 1, (NUM_CHAT_WINDOWS or 10) do
        local frame = _G["ChatFrame" .. index]
        if frame and frame.editBox then
            ApplyEditBoxAppearance(frame.editBox)
        end
    end
    if FCF_IterateActiveChatWindows then
        FCF_IterateActiveChatWindows(function(frame)
            if frame and frame.editBox then
                ApplyEditBoxAppearance(frame.editBox)
            end
        end)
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
