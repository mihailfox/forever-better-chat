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
        if region then
            if region.SetHeight then
                region:SetHeight(height)
            end
            if (regionInfo[2] == "Left" or regionInfo[2] == "Right"
                or regionInfo[2] == "FocusLeft" or regionInfo[2] == "FocusRight")
                and region.SetWidth then
                region:SetWidth(32)
            end
        end
    end

    local languageRegion = name and _G[name .. "Language"]
    if languageRegion and languageRegion.SetHeight then
        languageRegion:SetHeight(height)
    end
end

local function GetEditBoxHeight()
    return math.max(32, math.min(60, tonumber(NS.db.editBoxHeight) or 32))
end

local function ApplyEditBoxAppearance(editBox)
    local height = GetEditBoxHeight()
    local fontSize = math.max(14, math.min(44, tonumber(NS.db.editBoxFontSize) or 14))

    -- SetHeight alone is not sufficient on this client: the stock edit box
    -- keeps its template anchors. Apply explicit opposing anchors below so
    -- the frame's actual rectangle has the selected height.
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

    local height = GetEditBoxHeight()
    editBox:ClearAllPoints()

    local anchorMode = NS.db.editBoxAnchor
    if not anchorMode then
        anchorMode = NS.db.editBoxOnTop and "CHAT_TOP" or "CHAT_BOTTOM"
    end

    if anchorMode == "SCREEN_CENTER" then
        -- Keep the edit box's width aligned with its chat frame, but anchor its
        -- center point to UIParent so the input remains centered on the screen.
        local width = chatFrame.GetWidth and chatFrame:GetWidth() or 0
        if not width or width <= 0 then
            width = editBox.GetWidth and editBox:GetWidth() or 0
        end
        if width and width > 0 then
            editBox:SetWidth(width)
        end
        editBox:SetHeight(height)
        editBox:SetPoint(
            "CENTER",
            _G.UIParent,
            "CENTER",
            tonumber(NS.db.editBoxCenterXOffset) or 0,
            tonumber(NS.db.editBoxCenterYOffset) or 0
        )
    elseif anchorMode == "CHAT_TOP" then
        local tab = chatFrame.GetName and _G[chatFrame:GetName() .. "Tab"]
        local tabHeight = 0
        if tab and (not tab.IsShown or tab:IsShown()) and tab.GetHeight then
            tabHeight = tab:GetHeight() or 0
        end

        local bottomOffset = tabHeight + (tonumber(NS.db.editBoxVerticalOffset) or 4)
        -- Two opposite corners define the height through anchors instead of
        -- depending on the stock EditBox template's fixed 32px size.
        editBox:SetPoint("BOTTOMLEFT", chatFrame, "TOPLEFT", 0, bottomOffset)
        editBox:SetPoint("TOPRIGHT", chatFrame, "TOPRIGHT", 0, bottomOffset + height)
    else
        -- WoW Forever's stock anchor is below the chat frame. Recreate it
        -- using opposite corners so the configured height remains effective.
        local rightAnchor = chatFrame.ScrollBar or chatFrame
        editBox:SetPoint("TOPLEFT", chatFrame, "BOTTOMLEFT", -5, -2)
        editBox:SetPoint("BOTTOMRIGHT", rightAnchor, "BOTTOMRIGHT", 8, -2 - height)
    end

    ApplyEditBoxAppearance(editBox)
end

function NS.ApplyEditBoxAppearance()
    for index = 1, (NUM_CHAT_WINDOWS or 10) do
        local frame = _G["ChatFrame" .. index]
        if frame and frame.editBox then
            ApplyEditBoxPosition(frame)
        end
    end
    if FCF_IterateActiveChatWindows then
        FCF_IterateActiveChatWindows(function(frame)
            if frame and frame.editBox then
                ApplyEditBoxPosition(frame)
            end
        end)
    end
end

function NS.ApplyEditBoxPosition()
    NS.ApplyEditBoxAppearance()
end

function NS.InitChatLayout()
    NS.ApplyEditBoxPosition()
    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("UPDATE_CHAT_WINDOWS")
    watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    watcher:SetScript("OnEvent", NS.ApplyEditBoxPosition)
end
