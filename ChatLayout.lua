local _, NS = ...

local function CaptureDefaultAnchors(editBox)
    if editBox.fbcDefaultPoints then return end
    local points = {}
    local pointCount = select("#", editBox:GetPoint())
    for index = 1, pointCount do
        local point, relativeTo, relativePoint, x, y = select(index, editBox:GetPoint())
        points[#points + 1] = { point, relativeTo, relativePoint, x, y }
    end
    editBox.fbcDefaultPoints = points
end

local function RestoreEditBox(editBox)
    editBox:ClearAllPoints()
    for _, point in ipairs(editBox.fbcDefaultPoints or {}) do
        editBox:SetPoint(unpack(point))
    end
end

local function ApplyEditBoxPosition(chatFrame)
    local editBox = chatFrame and chatFrame.editBox
    if not editBox then return end
    CaptureDefaultAnchors(editBox)

    if NS.db.editBoxOnTop then
        editBox:ClearAllPoints()
        editBox:SetPoint("BOTTOMLEFT", chatFrame, "TOPLEFT", 0, 4)
        editBox:SetPoint("BOTTOMRIGHT", chatFrame, "TOPRIGHT", 0, 4)
    else
        RestoreEditBox(editBox)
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
