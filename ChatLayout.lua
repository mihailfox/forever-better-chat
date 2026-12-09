local _, NS = ...

local function ResizeEditBoxRegions(editBox, height)
    local name = editBox.GetName and editBox:GetName()
    local regions = {
        { "left", "Left" },
        { "mid", "Mid" },
        { "right", "Right" },
        { "focusLeft", "FocusLeft" },
        { "focusMid", "FocusMid" },
        { "focusRight", "FocusRight" },
    }

    for _, regionInfo in ipairs(regions) do
        local region = editBox[regionInfo[1]]
        if not region and name then
            region = _G[name .. regionInfo[2]]
        end
        if region and region.SetHeight then
            region:SetHeight(height)
        end
    end

    -- The language icon is another fixed-height region in the stock chat
    -- edit-box template on this client.
    local languageRegion = name and _G[name .. "Language"]
    if languageRegion and languageRegion.SetHeight then
        languageRegion:SetHeight(height)
    end
end

local function ApplyEditBoxAppearance(editBox)
    local height = tonumber(NS.db.editBoxHeight) or 32
    local fontSize = tonumber(NS.db.editBoxFontSize) or 14

    if editBox.SetHeight then
        editBox:SetHeight(height)
    end
    ResizeEditBoxRegions(editBox, height)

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
        editBox:SetPoint("BOTTOMLEFT", chatFrame, "TOPLEFT", 0, tabHeight + verticalOffset)
        editBox:SetPoint("BOTTOMRIGHT", chatFrame, "TOPRIGHT", 0, tabHeight + verticalOffset)
    elseif chatFrame.UpdateEditBoxPosition then
        chatFrame:UpdateEditBoxPosition()
    else
        editBox:ClearAllPoints()
        editBox:SetPoint("TOPLEFT", chatFrame, "BOTTOMLEFT", 0, -4)
        editBox:SetPoint("TOPRIGHT", chatFrame, "BOTTOMRIGHT", 0, -4)
    end

    -- Resize after anchors are restored because the stock position updater can
    -- also reset the edit box's geometry on some client builds.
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
