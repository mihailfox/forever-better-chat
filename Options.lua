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

local function CreateInput(parent, label, y, getter, setter, options)
    options = options or {}

    local labelText = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    labelText:SetPoint("TOPLEFT", 18, y)
    labelText:SetText(label)

    local input = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    input:SetSize(options.width or 76, 22)
    input:SetPoint("TOPLEFT", parent, "TOPLEFT", options.inputX or 205, y)
    input:SetAutoFocus(false)
    if options.numeric then
        input:SetNumeric(true)
    end
    if input.SetMaxLetters and options.maxLetters then
        input:SetMaxLetters(options.maxLetters)
    end
    input:SetText(tostring(getter() or ""))

    local function Commit(self)
        local text = self:GetText() or ""
        if options.numeric then
            local value = tonumber(text)
            if value then
                value = math.floor(value + 0.5)
                value = math.max(options.minimum or value, math.min(options.maximum or value, value))
                setter(value)
            end
        else
            text = text:gsub("^%s+", ""):gsub("%s+$", "")
            setter(text)
        end
        self:ClearFocus()
        self:SetText(tostring(getter() or ""))
    end

    input:SetScript("OnEnterPressed", Commit)
    input:SetScript("OnEditFocusLost", Commit)
    return input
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

    local scrollFrame = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -8)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -30, 8)
    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local currentScroll = self:GetVerticalScroll()
        local scrollRange = self:GetVerticalScrollRange()
        self:SetVerticalScroll(math.max(0, math.min(scrollRange, currentScroll - delta * 30)))
    end)

    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(560, 780)
    content:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", 0, 0)
    scrollFrame:SetScrollChild(content)

    CreateSection(content, "Chat layout", -18)
    CreateCheckbox(content, "Move chat edit box above the chat tabs", -48,
        function() return NS.db.editBoxOnTop end,
        function(value)
            NS.db.editBoxOnTop = value
            NS.ApplyEditBoxPosition()
        end
    )

    CreateInput(content, "Gap above chat tabs (px):", -78,
        function() return NS.db.editBoxVerticalOffset end,
        function(value)
            NS.db.editBoxVerticalOffset = value
            NS.ApplyEditBoxPosition()
        end,
        { numeric = true, minimum = 0, maximum = 100, inputX = 205 }
    )
    CreateInput(content, "Edit box height (px):", -108,
        function() return NS.db.editBoxHeight end,
        function(value)
            NS.db.editBoxHeight = value
            NS.ApplyEditBoxAppearance()
        end,
        { numeric = true, minimum = 18, maximum = 60, inputX = 205 }
    )
    CreateInput(content, "Edit box font size (px):", -138,
        function() return NS.db.editBoxFontSize end,
        function(value)
            NS.db.editBoxFontSize = value
            NS.ApplyEditBoxAppearance()
        end,
        { numeric = true, minimum = 8, maximum = 24, inputX = 205 }
    )

    CreateCheckbox(content, "Shorten built-in chat channel labels", -174,
        function() return NS.db.shortenChannels end,
        function(value)
            NS.db.shortenChannels = value
            NS.ApplyChannelNames()
        end
    )
    CreateCheckbox(content, "Shorten world channel labels", -202,
        function() return NS.db.shortenWorldChannels end,
        function(value) NS.db.shortenWorldChannels = value end
    )

    CreateSection(content, "World channel abbreviations (zone names are preserved)", -240)
    local worldChannelOptions = {
        { key = "General", label = "General" },
        { key = "Trade", label = "Trade" },
        { key = "LocalDefense", label = "Local defense" },
        { key = "LookingForGroup", label = "Looking for group" },
        { key = "WorldDefense", label = "World defense" },
    }
    local worldY = -270
    for _, option in ipairs(worldChannelOptions) do
        CreateInput(content, option.label .. ":", worldY,
            function() return NS.db.worldChannelNames[option.key] end,
            function(value) NS.db.worldChannelNames[option.key] = value end,
            { maxLetters = 8, inputX = 205 }
        )
        worldY = worldY - 28
    end

    CreateSection(content, "Mention alerts", -426)
    CreateCheckbox(content, "Enable @character-name alerts", -456,
        function() return NS.db.mentionAlerts.enabled end,
        function(value) NS.db.mentionAlerts.enabled = value end
    )
    CreateCheckbox(content, "Play a sound when I am mentioned", -484,
        function() return NS.db.mentionAlerts.sound end,
        function(value) NS.db.mentionAlerts.sound = value end
    )
    CreateCheckbox(content, "Flash chat tabs that receive the mentioning message", -512,
        function() return NS.db.mentionAlerts.flashTabs end,
        function(value) NS.db.mentionAlerts.flashTabs = value end
    )

    CreateSection(content, "Channels monitored for mentions", -556)
    local channelOptions = {
        { key = "PARTY", label = "Party" },
        { key = "INSTANCE", label = "Instance" },
        { key = "RAID", label = "Raid" },
        { key = "GUILD", label = "Guild and Officer" },
    }
    local y = -586
    for _, option in ipairs(channelOptions) do
        CreateCheckbox(content, option.label, y,
            function() return NS.db.mentionAlerts.alertChannels[option.key] end,
            function(value) NS.db.mentionAlerts.alertChannels[option.key] = value end
        )
        y = y - 28
    end

    local soundLabel = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    soundLabel:SetPoint("TOPLEFT", 18, y - 8)
    soundLabel:SetText("Sound kit ID:")

    local soundInput = CreateFrame("EditBox", nil, content, "InputBoxTemplate")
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
