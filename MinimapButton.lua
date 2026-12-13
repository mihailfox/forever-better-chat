local _, NS = ...

local BUTTON_SIZE = 31
local ICON_SIZE = 20
local DEFAULT_ANGLE = 220
local ICON_TEXTURE = "Interface\\AddOns\\ForeverBetterChat\\Textures\\MinimapIcon.tga"

local function GetWindowID(frame)
    local windowID = frame and frame.GetID and frame:GetID()
    if not windowID and frame and frame.GetName then
        local frameName = frame:GetName()
        windowID = tonumber((frameName or ""):match("^ChatFrame(%d+)$"))
    end
    return tonumber(windowID)
end

local function GetWindowLabel(frame)
    local frameName = frame and frame.GetName and frame:GetName()
    local windowID = GetWindowID(frame)
    local label

    if windowID and type(FCF_GetChatWindowInfo) == "function" then
        local configuredName = FCF_GetChatWindowInfo(windowID)
        if type(configuredName) == "string" and configuredName ~= "" then
            label = configuredName
        end
    end

    if not label and frame and type(frame.name) == "string" and frame.name ~= "" then
        label = frame.name
    end

    if not label and frameName then
        local tab = _G[frameName .. "Tab"]
        local tabText = tab and (tab.Text or tab.text)
        if tabText and tabText.GetText then
            local tabLabel = tabText:GetText()
            if type(tabLabel) == "string" and tabLabel ~= "" then
                label = tabLabel
            end
        end
    end

    return label or frameName or "Chat window", windowID, frameName
end

local function GetNotificationWindows()
    local windows = {}
    local nameCounts = {}

    NS.ForEachNotificationChatFrame(function(frame)
        local label, windowID, frameName = GetWindowLabel(frame)
        windows[#windows + 1] = {
            frame = frame,
            label = label,
            windowID = windowID,
            frameName = frameName,
        }
        nameCounts[label] = (nameCounts[label] or 0) + 1
    end)

    for _, entry in ipairs(windows) do
        if nameCounts[entry.label] > 1 then
            local identity = entry.windowID or entry.frameName or "?"
            entry.label = string.format("%s (%s)", entry.label, tostring(identity))
        end
    end

    return windows
end

local function RefreshButtonVisual(button)
    local enabled = NS.db and NS.db.notificationsEnabled ~= false
    if button.icon then
        if enabled then
            button.icon:SetVertexColor(1, 1, 1, 1)
        else
            button.icon:SetVertexColor(0.45, 0.45, 0.45, 0.85)
        end
    end
end

local function ShowButtonTooltip(button)
    if not GameTooltip then return end

    local notificationsEnabled = NS.db and NS.db.notificationsEnabled ~= false
    local mentionsEnabled = NS.db and NS.db.mentionAlerts and NS.db.mentionAlerts.enabled

    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:AddLine("Forever Better Chat", 1, 0.82, 0.35)
    GameTooltip:AddLine(
        "All notifications: " .. (notificationsEnabled and "ON" or "OFF"),
        notificationsEnabled and 0.3 or 1,
        notificationsEnabled and 1 or 0.3,
        0.3
    )
    GameTooltip:AddLine("Mentions: " .. (mentionsEnabled and "ON" or "OFF"), 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Left-click: toggle all notifications", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Alt + left-click: open settings", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Right-click: per-window controls", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Drag: move button around minimap", 0.8, 0.8, 0.8)
    GameTooltip:Show()
end

local function AddMenuItem(level, text, checked, onClick)
    local info = UIDropDownMenu_CreateInfo()
    info.text = text
    info.isNotRadio = true
    info.checked = checked == true
    info.func = onClick
    UIDropDownMenu_AddButton(info, level)
end

local function InitializeMenu(_, level)
    if level ~= 1 then return end

    local globalEnabled = NS.db.notificationsEnabled ~= false
    local status = UIDropDownMenu_CreateInfo()
    status.text = "All notifications: " .. (globalEnabled and "ON" or "OFF")
    status.isTitle = true
    status.notCheckable = true
    UIDropDownMenu_AddButton(status, level)

    local windowsTitle = UIDropDownMenu_CreateInfo()
    windowsTitle.text = "CHAT WINDOWS"
    windowsTitle.isTitle = true
    windowsTitle.notCheckable = true
    UIDropDownMenu_AddButton(windowsTitle, level)

    local windows = GetNotificationWindows()
    for _, entry in ipairs(windows) do
        local frame = entry.frame
        local label = entry.label
        local settings = NS.GetChatTabNotificationSettings(frame)
        local enabled = settings and settings.enabled
            and (settings.flash or settings.sound)

        AddMenuItem(level, label, enabled, function()
            NS.SetChatTabNotificationsEnabled(frame, not enabled)
            if NS.RefreshChatNotificationOptions then
                NS.RefreshChatNotificationOptions()
            end
            CloseDropDownMenus()
        end)
    end

    local mentionsTitle = UIDropDownMenu_CreateInfo()
    mentionsTitle.text = "MENTIONS"
    mentionsTitle.isTitle = true
    mentionsTitle.notCheckable = true
    UIDropDownMenu_AddButton(mentionsTitle, level)

    AddMenuItem(
        level,
        "All mention alerts",
        NS.db.mentionAlerts.enabled,
        function()
            NS.db.mentionAlerts.enabled = not NS.db.mentionAlerts.enabled
            if NS.RefreshMinimapButton then
                NS.RefreshMinimapButton()
            end
            CloseDropDownMenus()
        end
    )
end

local function OpenContextMenu(menuFrame)
    ToggleDropDownMenu(1, nil, menuFrame, "cursor", 0, 0)
end

local function NormalizeAngle(angle)
    local numeric = tonumber(angle) or DEFAULT_ANGLE
    return ((numeric + 180) % 360) - 180
end

local function PositionButton(button)
    local angle = math.rad(NormalizeAngle(NS.db.minimapButtonAngle))
    local radius = (Minimap:GetWidth() / 2) + 5
    button:ClearAllPoints()
    button:SetPoint(
        "CENTER",
        Minimap,
        "CENTER",
        math.cos(angle) * radius,
        math.sin(angle) * radius
    )
end

local function UpdateDragPosition(button)
    if not GetCursorPosition then return end

    local cursorX, cursorY = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale() or 1
    local minimapX, minimapY = Minimap:GetCenter()
    cursorX = cursorX / scale
    cursorY = cursorY / scale

    local angle = math.deg(math.atan2(cursorY - minimapY, cursorX - minimapX))
    NS.db.minimapButtonAngle = NormalizeAngle(angle)
    PositionButton(button)
end

function NS.RefreshMinimapButton()
    if not NS.minimapButton then return end
    RefreshButtonVisual(NS.minimapButton)
end

function NS.InitMinimapButton()
    if not Minimap or NS.minimapButton then return end

    local button = CreateFrame("Button", "ForeverBetterChatMinimapButton", Minimap)
    button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 5)
    button:SetMovable(true)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetClampedToScreen(true)

    -- Match the minimap icon construction used by Forever Announcers:
    -- crop both the icon and backing with the same circular alpha mask.
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON_TEXTURE)
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetPoint("CENTER", 0, 1)
    button.icon = icon

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetSize(ICON_SIZE, ICON_SIZE)
    background:SetPoint("CENTER", 0, 1)

    local mask = button:CreateMaskTexture()
    mask:SetTexture(
        "Interface\\CharacterFrame\\TempPortraitAlphaMask",
        "CLAMPTOBLACKADDITIVE",
        "CLAMPTOBLACKADDITIVE"
    )
    mask:SetSize(ICON_SIZE, ICON_SIZE)
    mask:SetPoint("CENTER", 0, 1)
    icon:AddMaskTexture(mask)
    background:AddMaskTexture(mask)

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT")

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    highlight:SetAllPoints(button)
    highlight:SetBlendMode("ADD")

    local menuFrame = CreateFrame(
        "Frame",
        "ForeverBetterChatMinimapMenu",
        UIParent,
        "UIDropDownMenuTemplate"
    )
    UIDropDownMenu_Initialize(menuFrame, InitializeMenu, "MENU")
    button.menuFrame = menuFrame

    button:SetScript("OnClick", function(self, mouseButton)
        if mouseButton == "RightButton" then
            OpenContextMenu(self.menuFrame)
            return
        end

        if mouseButton == "LeftButton" then
            if IsAltKeyDown and IsAltKeyDown() then
                if NS.OpenOptions then NS.OpenOptions() end
                return
            end

            NS.db.notificationsEnabled = not NS.db.notificationsEnabled
            RefreshButtonVisual(self)
            if GameTooltip and GameTooltip:IsOwned(self) then
                ShowButtonTooltip(self)
            end
        end
    end)

    button:SetScript("OnDragStart", function(self)
        if IsAltKeyDown and IsAltKeyDown() then return end
        self:SetScript("OnUpdate", UpdateDragPosition)
    end)

    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        UpdateDragPosition(self)
        NS.db.minimapButtonAngle = NormalizeAngle(NS.db.minimapButtonAngle)
    end)

    button:SetScript("OnEnter", ShowButtonTooltip)
    button:SetScript("OnLeave", function()
        if GameTooltip then GameTooltip:Hide() end
    end)

    NS.minimapButton = button
    PositionButton(button)
    RefreshButtonVisual(button)

    if Minimap.HookScript then
        Minimap:HookScript("OnSizeChanged", function()
            PositionButton(button)
        end)
    end
end
