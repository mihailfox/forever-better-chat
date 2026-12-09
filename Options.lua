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

local function CreateSlider(parent, label, y, minimum, maximum, step, getter, setter)
    local labelText = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    labelText:SetPoint("TOPLEFT", 18, y)
    labelText:SetText(label)

    local valueText = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    valueText:SetPoint("TOPLEFT", 390, y)
    valueText:SetWidth(55)
    valueText:SetJustifyH("RIGHT")

    local slider = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, y - 22)
    slider:SetWidth(350)
    slider:SetHeight(16)
    slider:SetMinMaxValues(minimum, maximum)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then
        slider:SetObeyStepOnDrag(true)
    end

    local function UpdateValue(value, apply)
        local snapped = minimum + math.floor(((value - minimum) / step) + 0.5) * step
        snapped = math.max(minimum, math.min(maximum, snapped))
        valueText:SetText(string.format("%.0f", snapped))
        if apply then
            setter(snapped)
        end
    end

    local initialValue = tonumber(getter()) or minimum
    initialValue = minimum + math.floor(((initialValue - minimum) / step) + 0.5) * step
    initialValue = math.max(minimum, math.min(maximum, initialValue))
    slider:SetValue(initialValue)
    UpdateValue(slider:GetValue(), false)
    slider:SetScript("OnValueChanged", function(_, value)
        UpdateValue(value, true)
    end)

    return slider
end

local function CreateDropdown(parent, label, y, choices, getter, setter, width)
    local labelText = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    labelText:SetPoint("TOPLEFT", 18, y)
    labelText:SetText(label)

    local dropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    dropdown:SetPoint("TOPLEFT", parent, "TOPLEFT", 190, y + 5)
    UIDropDownMenu_SetWidth(dropdown, width or 135)
    UIDropDownMenu_JustifyText(dropdown, "LEFT")

    local function FindChoice(value)
        for _, choice in ipairs(choices) do
            if choice.value == value then
                return choice
            end
        end
        return nil
    end

    UIDropDownMenu_Initialize(dropdown, function(_, level)
        for _, choice in ipairs(choices) do
            local choiceValue = choice.value
            local choiceLabel = choice.label
            local info = UIDropDownMenu_CreateInfo()
            info.text = choiceLabel
            info.value = choiceValue
            info.checked = getter() == choiceValue
            info.func = function()
                setter(choiceValue)
                UIDropDownMenu_SetSelectedValue(dropdown, choiceValue)
                UIDropDownMenu_SetText(dropdown, choiceLabel)
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    local currentValue = getter()
    local currentChoice = FindChoice(currentValue)
    UIDropDownMenu_SetSelectedValue(dropdown, currentValue)
    UIDropDownMenu_SetText(dropdown, currentChoice and currentChoice.label or tostring(currentValue or ""))

    return dropdown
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
    content:SetSize(560, 990)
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

    CreateSlider(content, "Gap above chat tabs (px):", -82, 0, 100, 1,
        function() return NS.db.editBoxVerticalOffset end,
        function(value)
            NS.db.editBoxVerticalOffset = value
            NS.ApplyEditBoxPosition()
        end
    )
    CreateSlider(content, "Edit box height (px):", -140, 32, 60, 2,
        function() return NS.db.editBoxHeight end,
        function(value)
            NS.db.editBoxHeight = value
            NS.ApplyEditBoxAppearance()
        end
    )
    CreateSlider(content, "Edit box font size (px):", -198, 14, 44, 2,
        function() return NS.db.editBoxFontSize end,
        function(value)
            NS.db.editBoxFontSize = value
            NS.ApplyEditBoxAppearance()
        end
    )

    CreateCheckbox(content, "Shorten built-in chat channel labels", -250,
        function() return NS.db.shortenChannels end,
        function(value)
            NS.db.shortenChannels = value
            NS.ApplyChannelNames()
        end
    )
    CreateCheckbox(content, "Shorten world channel labels", -278,
        function() return NS.db.shortenWorldChannels end,
        function(value) NS.db.shortenWorldChannels = value end
    )

    CreateSection(content, "World channel abbreviations", -320)
    local worldChannelOptions = {
        {
            key = "General",
            label = "General:",
            choices = {
                { label = "Gen", value = "Gen" },
                { label = "G", value = "G" },
                { label = "General", value = "General" },
            },
        },
        {
            key = "Trade",
            label = "Trade:",
            choices = {
                { label = "Tr", value = "Tr" },
                { label = "T", value = "T" },
                { label = "Trade", value = "Trade" },
            },
        },
        {
            key = "LocalDefense",
            label = "Local defense:",
            choices = {
                { label = "LD", value = "LD" },
                { label = "Def", value = "Def" },
                { label = "Local", value = "Local" },
            },
        },
        {
            key = "LookingForGroup",
            label = "Looking for group:",
            choices = {
                { label = "LFG", value = "LFG" },
                { label = "LF", value = "LF" },
                { label = "Group", value = "Group" },
            },
        },
        {
            key = "WorldDefense",
            label = "World defense:",
            choices = {
                { label = "WD", value = "WD" },
                { label = "WDef", value = "WDef" },
                { label = "World", value = "World" },
            },
        },
    }

    local worldY = -350
    for _, option in ipairs(worldChannelOptions) do
        local key = option.key
        CreateDropdown(content, option.label, worldY, option.choices,
            function() return NS.db.worldChannelNames[key] end,
            function(value) NS.db.worldChannelNames[key] = value end,
            120
        )
        worldY = worldY - 34
    end

    CreateSection(content, "Mention autocomplete", -540)
    CreateCheckbox(content, "Enable @mention autocomplete", -570,
        function() return NS.db.mentionAutocomplete end,
        function(value)
            NS.db.mentionAutocomplete = value
            if NS.ApplyMentionAutocomplete then NS.ApplyMentionAutocomplete() end
        end
    )

    CreateSection(content, "Mention alerts", -620)
    CreateCheckbox(content, "Enable @character-name alerts", -650,
        function() return NS.db.mentionAlerts.enabled end,
        function(value) NS.db.mentionAlerts.enabled = value end
    )
    CreateCheckbox(content, "Play a sound when I am mentioned", -678,
        function() return NS.db.mentionAlerts.sound end,
        function(value) NS.db.mentionAlerts.sound = value end
    )
    CreateCheckbox(content, "Flash chat tabs that receive the mentioning message", -706,
        function() return NS.db.mentionAlerts.flashTabs end,
        function(value) NS.db.mentionAlerts.flashTabs = value end
    )

    CreateCheckbox(content, "Also alert when my character name appears without @", -734,
        function() return NS.db.mentionAlerts.alertOnBareName end,
        function(value) NS.db.mentionAlerts.alertOnBareName = value end
    )

    CreateSection(content, "Channels monitored for mentions", -778)
    local channelOptions = {
        { key = "PARTY", label = "Party" },
        { key = "INSTANCE", label = "Instance" },
        { key = "RAID", label = "Raid" },
        { key = "GUILD", label = "Guild and Officer" },
    }
    local y = -808
    for _, option in ipairs(channelOptions) do
        CreateCheckbox(content, option.label, y,
            function() return NS.db.mentionAlerts.alertChannels[option.key] end,
            function(value) NS.db.mentionAlerts.alertChannels[option.key] = value end
        )
        y = y - 28
    end

    local soundChoices = {
        { label = "Default alert (3081)", value = 3081 },
        { label = "Raid warning", value = SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959 },
        { label = "Level up", value = SOUNDKIT and SOUNDKIT.LEVELUP or 888 },
        { label = "UI click", value = SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856 },
        { label = "Menu open", value = SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPEN or 850 },
    }
    CreateDropdown(content, "Mention sound:", -938, soundChoices,
        function() return NS.db.mentionAlerts.soundKit or 3081 end,
        function(value) NS.db.mentionAlerts.soundKit = value end,
        145
    )

    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
        NS.categoryID = category:GetID()
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end
