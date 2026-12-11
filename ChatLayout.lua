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

local function GetEditBoxRegion(editBox, field, suffix)
    local region = editBox[field]
    if not region and suffix and editBox.GetName then
        local name = editBox:GetName()
        if name then
            region = _G[name .. suffix]
        end
    end
    return region
end

local function RefreshEditBoxHeaderLayout(editBox)
    if not editBox or not editBox.SetTextInsets then return end

    local header = GetEditBoxRegion(editBox, "header", "Header")
    if not header or (header.IsShown and not header:IsShown()) then return end

    local editBoxWidth = editBox.GetWidth and editBox:GetWidth() or 0
    if not editBoxWidth or editBoxWidth <= 0 then return end

    local headerWidth = header.GetStringWidth and header:GetStringWidth() or 0
    if not headerWidth or headerWidth <= 0 then
        headerWidth = header.GetWidth and header:GetWidth() or 0
    end

    local headerSuffix = GetEditBoxRegion(editBox, "headerSuffix", "HeaderSuffix")
    local effectiveHeaderWidth = headerWidth
    if headerWidth > editBoxWidth / 2 then
        header:SetWidth(editBoxWidth / 2)
        effectiveHeaderWidth = editBoxWidth / 2
        if headerSuffix then headerSuffix:Show() end
    else
        header:SetWidth(0)
        if headerSuffix then headerSuffix:Hide() end
    end

    if headerSuffix and headerSuffix.IsShown and headerSuffix:IsShown() then
        effectiveHeaderWidth = effectiveHeaderWidth + (headerSuffix.GetWidth and headerSuffix:GetWidth() or 0)
    end

    editBox:SetTextInsets(15 + effectiveHeaderWidth, 13, 0, 0)
end

NS.RefreshEditBoxHeaderLayout = RefreshEditBoxHeaderLayout

local function ApplyEditBoxAppearance(editBox)
    local height = GetEditBoxHeight()
    local fontSize = math.max(14, math.min(44, tonumber(NS.db.editBoxFontSize) or 14))

    if editBox.SetHeight then
        editBox:SetHeight(height)
    end
    ResizeEditBoxRegions(editBox, height)

    local fontFile, _, fontFlags
    if editBox.GetFont and editBox.SetFont then
        fontFile, _, fontFlags = editBox:GetFont()
        if fontFile then
            editBox:SetFont(fontFile, fontSize, fontFlags)
        end
    end

    -- Channel header and suffix are independent FontStrings; use their own
    -- configured size while retaining the same font face and outline.
    local headerFontSize = math.max(10, math.min(44, tonumber(NS.db.editBoxHeaderFontSize) or 14))
    local function ApplyHeaderFontSize(region)
        if region and region.GetFont and region.SetFont then
            local regionFont, _, regionFlags = region:GetFont()
            region:SetFont(fontFile or regionFont, headerFontSize, fontFlags or regionFlags)
        end
    end

    local header = GetEditBoxRegion(editBox, "header", "Header")
    local headerSuffix = GetEditBoxRegion(editBox, "headerSuffix", "HeaderSuffix")
    ApplyHeaderFontSize(header)
    ApplyHeaderFontSize(headerSuffix)

    RefreshEditBoxHeaderLayout(editBox)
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
        -- Keep the top edge fixed below the chat frame. Let SetHeight grow
        -- the edit box downward rather than pulling its top edge into chat.
        local rightAnchor = chatFrame.ScrollBar or chatFrame
        editBox:SetPoint("TOPLEFT", chatFrame, "BOTTOMLEFT", -5, -2)
        editBox:SetPoint("TOPRIGHT", rightAnchor, "BOTTOMRIGHT", 8, -2)
        editBox:SetHeight(height)
    end

    ApplyEditBoxAppearance(editBox)
end

local function ApplyEditBoxForInstance(editBox)
    if not editBox then return end

    local chatFrame = editBox.chatFrame
    if not chatFrame and editBox.GetParent then
        local parent = editBox:GetParent()
        if parent and parent.editBox == editBox then
            chatFrame = parent
        end
    end

    if chatFrame then
        ApplyEditBoxPosition(chatFrame)
    else
        ApplyEditBoxAppearance(editBox)
    end
end

local function InstallEditBoxHooks(editBox)
    if not editBox or editBox.fbcLayoutHooksInstalled or not hooksecurefunc then return end

    -- WoW Forever uses the Mainline mixin method on each edit-box instance.
    -- The older global functions are only used as a fallback on legacy clients.
    if type(editBox.UpdateHeader) == "function" then
        hooksecurefunc(editBox, "UpdateHeader", ApplyEditBoxForInstance)
    elseif type(ChatEdit_UpdateHeader) == "function" then
        hooksecurefunc("ChatEdit_UpdateHeader", function(updatedEditBox)
            if updatedEditBox == editBox then
                ApplyEditBoxForInstance(updatedEditBox)
            end
        end)
    end

    if type(editBox.OnEditFocusGained) == "function" then
        hooksecurefunc(editBox, "OnEditFocusGained", ApplyEditBoxForInstance)
    elseif type(ChatEdit_ActivateChat) == "function" then
        hooksecurefunc("ChatEdit_ActivateChat", function(activatedEditBox)
            if activatedEditBox == editBox then
                ApplyEditBoxForInstance(activatedEditBox)
            end
        end)
    end

    editBox.fbcLayoutHooksInstalled = true
end

local function ForEachEditBox(callback)
    for index = 1, (NUM_CHAT_WINDOWS or 10) do
        local frame = _G["ChatFrame" .. index]
        if frame and frame.editBox then
            callback(frame.editBox, frame)
        end
    end

    if FCF_IterateActiveChatWindows then
        FCF_IterateActiveChatWindows(function(frame)
            if frame and frame.editBox then
                callback(frame.editBox, frame)
            end
        end)
    end
end

function NS.ApplyEditBoxAppearance()
    ForEachEditBox(function(editBox, chatFrame)
        InstallEditBoxHooks(editBox)
        ApplyEditBoxPosition(chatFrame)
    end)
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
