local _, NS = ...

local function CreateCheckbox(parent, label, y, getter, setter)
    local check = CreateFrame("CheckButton", nil, parent, "InterfaceOptionsCheckButtonTemplate")
    check:SetPoint("TOPLEFT", 18, y)
    check.Text:SetText(label)
    check:SetChecked(getter())
    check:SetScript("OnClick", function(self)
        setter(self:GetChecked())
    end)
    return check
end

local function CreateSection(parent, label, y)
    local heading = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    heading:SetPoint("TOPLEFT", 18, y)
    heading:SetText(label)
end

function NS.OpenOptions()
    if NS.categoryID and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(NS.categoryID)
    elseif InterfaceOptionsFrame_OpenToCategory and NS.panel then
        InterfaceOptionsFrame_OpenToCategory(NS.panel)
        InterfaceOptionsFrame_OpenToCategory(NS.panel)
    end
end

function NS.InitOptions()
    local panel = CreateFrame("Frame")
    panel.name = "Forever Better Chat"
    NS.panel = panel

    CreateSection(panel, "Chat layout", -18)
    CreateCheckbox(panel, "Move chat edit box above the chat window", -48,
        function() return NS.db.editBoxOnTop end,
        function(value)
            NS.db.editBoxOnTop = value
            NS.ApplyEditBoxPosition()
        end
    )

    CreateCheckbox(panel, "Shorten channel names", -76,
        function() return NS.db.shortenChannels end,
        function(value) NS.db.shortenChannels = value end
    )

    CreateSection(panel, "Mention alerts", -120)
    CreateCheckbox(panel, "Enable @character-name alerts", -150,
        function() return NS.db.mentionAlerts.enabled end,
        function(value) NS.db.mentionAlerts.enabled = value end
    )
    CreateCheckbox(panel, "Play a sound when I am mentioned", -178,
        function() return NS.db.mentionAlerts.sound end,
        function(value) NS.db.mentionAlerts.sound = value end
    )
    CreateCheckbox(panel, "Flash chat tabs that receive the mentioning message", -206,
        function() return NS.db.mentionAlerts.flashTabs end,
        function(value) NS.db.mentionAlerts.flashTabs = value end
    )

    CreateSection(panel, "Channels monitored for mentions", -250)
    local channelOptions = {
        { key = "PARTY", label = "Party" },
        { key = "INSTANCE", label = "Instance" },
        { key = "RAID", label = "Raid" },
        { key = "GUILD", label = "Guild and Officer" },
    }
    local y = -280
    for _, option in ipairs(channelOptions) do
        CreateCheckbox(panel, option.label, y,
            function() return NS.db.mentionAlerts.alertChannels[option.key] end,
            function(value) NS.db.mentionAlerts.alertChannels[option.key] = value end
        )
        y = y - 28
    end

    local soundLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    soundLabel:SetPoint("TOPLEFT", 18, y - 8)
    soundLabel:SetText("Sound kit ID:")

    local soundInput = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
    soundInput:SetSize(70, 22)
    soundInput:SetPoint("LEFT", soundLabel, "RIGHT", 8, 0)
    soundInput:SetAutoFocus(false)
    soundInput:SetNumeric(true)
    soundInput:SetText(tostring(NS.db.mentionAlerts.soundKit or 3081))
    soundInput:SetScript("OnEnterPressed", function(self)
        local value = tonumber(self:GetText())
        if value and value > 0 then
            NS.db.mentionAlerts.soundKit = value
        end
        self:ClearFocus()
    end)
    soundInput:SetScript("OnEditFocusLost", function(self)
        self:SetText(tostring(NS.db.mentionAlerts.soundKit or 3081))
    end)

    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
        NS.categoryID = category:GetID()
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end
