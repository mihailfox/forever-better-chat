local _, NS = ...

local ADDON_ICON = "Interface\\Icons\\INV_Misc_Note_01"

local function CreatePageHeader(parent, titleText, description)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(30, 30)
    icon:SetTexture(ADDON_ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("TOPLEFT", 16, -16)

    local title = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("LEFT", icon, "RIGHT", 10, 0)
    title:SetText(titleText)

    local sub = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -10)
    sub:SetWidth(500)
    sub:SetText(description)
end

local function CreateSection(parent, label, y)
    local heading = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    heading:SetPoint("TOPLEFT", 18, y)
    heading:SetText(label)

    local divider = parent:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(0.35, 0.35, 0.35, 0.55)
    divider:SetPoint("TOPLEFT", 18, y - 24)
    divider:SetSize(500, 1)
end

local function CreateScrollableContent(panel, contentHeight)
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
    content:SetSize(560, contentHeight)
    content:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", 0, 0)
    scrollFrame:SetScrollChild(content)

    return content
end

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

local function OpenCategory(categoryID, panel)
    if categoryID and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(categoryID)
    elseif InterfaceOptionsFrame_OpenToCategory and panel then
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel)
    end
end

local function RegisterSubcategory(panel, idField)
    if Settings and Settings.RegisterCanvasLayoutSubcategory and NS.category then
        local category = Settings.RegisterCanvasLayoutSubcategory(NS.category, panel, panel.name)
        NS[idField] = category:GetID()
    elseif Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
        NS[idField] = category:GetID()
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
        NS[idField] = nil
    end
end

local function CreateNavigationButton(parent, x, y, label, description, categoryIDField, targetPanelField)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(220, 28)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    button:SetText(label)
    button:SetScript("OnClick", function()
        OpenCategory(NS[categoryIDField], NS[targetPanelField])
    end)

    local hint = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 3, -6)
    hint:SetWidth(215)
    hint:SetText(description)
    return button
end

local function CreateHomePanel()
    local panel = CreateFrame("Frame")
    panel.name = "Forever Better Chat"
    NS.panel = panel

    CreatePageHeader(
        panel,
        "Forever Better Chat",
        "Configure the chat input box, channel labels, and mention notifications. Select a section below or expand Forever Better Chat in the Settings sidebar."
    )

    CreateNavigationButton(
        panel, 18, -100, "Chat Layout",
        "Position the chat input box and adjust its size and font.",
        "layoutCategoryID", "layoutPanel"
    )
    CreateNavigationButton(
        panel, 270, -100, "Channel Labels",
        "Control built-in channel abbreviations and world-channel names.",
        "channelCategoryID", "channelPanel"
    )
    local mentionButton = CreateNavigationButton(
        panel, 18, -190, "Mentions",
        "Configure @mention autocomplete, alert behavior, monitored channels, and sound.",
        "mentionCategoryID", "mentionPanel"
    )

    local footer = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    footer:SetPoint("TOPLEFT", mentionButton, "BOTTOMLEFT", 3, -28)
    footer:SetWidth(470)
    footer:SetText("Changes are saved automatically to your Forever Better Chat profile.")
    return panel
end

local function CreateChatLayoutPanel()
    local panel = CreateFrame("Frame")
    panel.name = "Chat Layout"
    NS.layoutPanel = panel

    CreatePageHeader(panel, "Chat Layout", "Control the placement and appearance of the chat input box.")

    CreateSection(panel, "Placement", -88)
    CreateCheckbox(panel, "Move chat edit box above the chat tabs", -124,
        function() return NS.db.editBoxOnTop end,
        function(value)
            NS.db.editBoxOnTop = value
            NS.ApplyEditBoxPosition()
        end
    )
    CreateSlider(panel, "Gap above chat tabs (px):", -166, 0, 100, 1,
        function() return NS.db.editBoxVerticalOffset end,
        function(value)
            NS.db.editBoxVerticalOffset = value
            NS.ApplyEditBoxPosition()
        end
    )

    CreateSection(panel, "Size and typography", -240)
    CreateSlider(panel, "Edit box height (px):", -276, 32, 60, 2,
        function() return NS.db.editBoxHeight end,
        function(value)
            NS.db.editBoxHeight = value
            NS.ApplyEditBoxAppearance()
        end
    )
    CreateSlider(panel, "Edit box font size (px):", -336, 14, 44, 2,
        function() return NS.db.editBoxFontSize end,
        function(value)
            NS.db.editBoxFontSize = value
            NS.ApplyEditBoxAppearance()
        end
    )

    RegisterSubcategory(panel, "layoutCategoryID")
end

local function CreateChannelLabelsPanel()
    local panel = CreateFrame("Frame")
    panel.name = "Channel Labels"
    NS.channelPanel = panel

    CreatePageHeader(panel, "Channel Labels", "Choose how long channel names are displayed in the chat window.")

    CreateSection(panel, "Built-in channels", -88)
    CreateCheckbox(panel, "Shorten built-in chat channel labels", -124,
        function() return NS.db.shortenChannels end,
        function(value)
            NS.db.shortenChannels = value
            NS.ApplyChannelNames()
        end
    )

    CreateSection(panel, "World channels", -180)
    CreateCheckbox(panel, "Shorten world channel labels", -216,
        function() return NS.db.shortenWorldChannels end,
        function(value)
            NS.db.shortenWorldChannels = value
        end
    )

    CreateSection(panel, "World-channel abbreviations", -272)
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

    local worldY = -310
    for _, option in ipairs(worldChannelOptions) do
        local key = option.key
        CreateDropdown(panel, option.label, worldY, option.choices,
            function() return NS.db.worldChannelNames[key] end,
            function(value) NS.db.worldChannelNames[key] = value end,
            120
        )
        worldY = worldY - 38
    end

    RegisterSubcategory(panel, "channelCategoryID")
end

local function CreateMentionsPanel()
    local panel = CreateFrame("Frame")
    panel.name = "Mentions"
    NS.mentionPanel = panel

    -- The complete settings page lives inside a scroll child so the sound
    -- selector, output channel, and preview remain accessible on short windows.
    local content = CreateScrollableContent(panel, 700)

    CreatePageHeader(content, "Mentions", "Choose how @mentions are suggested and when matching messages trigger an alert.")

    CreateSection(content, "Autocomplete", -88)
    CreateCheckbox(content, "Enable @mention autocomplete", -124,
        function() return NS.db.mentionAutocomplete end,
        function(value)
            NS.db.mentionAutocomplete = value
            if NS.ApplyMentionAutocomplete then NS.ApplyMentionAutocomplete() end
        end
    )

    CreateSection(content, "Alert behavior", -176)
    CreateCheckbox(content, "Enable @character-name alerts", -212,
        function() return NS.db.mentionAlerts.enabled end,
        function(value) NS.db.mentionAlerts.enabled = value end
    )
    CreateCheckbox(content, "Play a sound when I am mentioned", -240,
        function() return NS.db.mentionAlerts.sound end,
        function(value) NS.db.mentionAlerts.sound = value end
    )
    CreateCheckbox(content, "Flash chat tabs that receive the mentioning message", -268,
        function() return NS.db.mentionAlerts.flashTabs end,
        function(value) NS.db.mentionAlerts.flashTabs = value end
    )
    CreateCheckbox(content, "Also alert when my character name appears without @", -296,
        function() return NS.db.mentionAlerts.alertOnBareName end,
        function(value) NS.db.mentionAlerts.alertOnBareName = value end
    )

    CreateSection(content, "Channels monitored for mentions", -344)
    local channelOptions = {
        { key = "PARTY", label = "Party" },
        { key = "INSTANCE", label = "Instance" },
        { key = "RAID", label = "Raid" },
        { key = "GUILD", label = "Guild and Officer" },
    }
    local y = -380
    for _, option in ipairs(channelOptions) do
        CreateCheckbox(content, option.label, y,
            function() return NS.db.mentionAlerts.alertChannels[option.key] end,
            function(value) NS.db.mentionAlerts.alertChannels[option.key] = value end
        )
        y = y - 28
    end

    local soundChoices = {
        { label = "Default alert / Tell message", value = SOUNDKIT and SOUNDKIT.TELL_MESSAGE or 3081 },
        { label = "Raid warning", value = SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959 },
        { label = "Ready check", value = SOUNDKIT and SOUNDKIT.READY_CHECK or 8960 },
        { label = "Main menu open", value = SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPEN or 850 },
        { label = "Main menu close", value = SOUNDKIT and SOUNDKIT.IG_MAINMENU_CLOSE or 851 },
        { label = "UI option enabled", value = SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856 },
        { label = "UI option disabled", value = SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF or 857 },
        { label = "Quest log open", value = SOUNDKIT and SOUNDKIT.IG_QUEST_LOG_OPEN or 844 },
        { label = "Quest log close", value = SOUNDKIT and SOUNDKIT.IG_QUEST_LOG_CLOSE or 845 },
        { label = "Quest completed", value = SOUNDKIT and SOUNDKIT.IG_QUEST_LIST_COMPLETE or 878 },
        { label = "Loot window", value = SOUNDKIT and SOUNDKIT.LOOT_WINDOW_OPEN_EMPTY or 1264 },
        { label = "Map ping", value = SOUNDKIT and SOUNDKIT.MAP_PING or 3175 },
        { label = "Auction house open", value = SOUNDKIT and SOUNDKIT.AUCTION_WINDOW_OPEN or 5274 },
        { label = "Auction house close", value = SOUNDKIT and SOUNDKIT.AUCTION_WINDOW_CLOSE or 5275 },
        { label = "Tutorial popup", value = SOUNDKIT and SOUNDKIT.TUTORIAL_POPUP or 7355 },
        { label = "Item repair", value = SOUNDKIT and SOUNDKIT.ITEM_REPAIR or 7994 },
        { label = "Enter PvP queue", value = SOUNDKIT and SOUNDKIT.PVP_ENTER_QUEUE or 8458 },
        { label = "Guild vault open", value = SOUNDKIT and SOUNDKIT.GUILD_VAULT_OPEN or 12188 },
        { label = "Guild vault close", value = SOUNDKIT and SOUNDKIT.GUILD_VAULT_CLOSE or 12189 },
        { label = "Boss emote warning", value = SOUNDKIT and SOUNDKIT.RAID_BOSS_EMOTE_WARNING or 12197 },
        { label = "Alarm clock warning", value = SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_2 or 12867 },
    }
    CreateSection(content, "Alert sound", -510)
    CreateDropdown(content, "Mention sound:", -546, soundChoices,
        function() return NS.db.mentionAlerts.soundKit or 3081 end,
        function(value) NS.db.mentionAlerts.soundKit = value end,
        185
    )

    local soundChannelChoices = {
        { label = "Master", value = "Master" },
        { label = "Sound Effects (SFX)", value = "SFX" },
        { label = "Music", value = "Music" },
        { label = "Ambience", value = "Ambience" },
        { label = "Dialog", value = "Dialog" },
    }
    CreateDropdown(content, "Output channel:", -594, soundChannelChoices,
        function() return NS.db.mentionAlerts.soundChannel or "Master" end,
        function(value) NS.db.mentionAlerts.soundChannel = value end,
        185
    )

    local previewButton = CreateFrame("Button", nil, content, "UIPanelButtonTemplate")
    previewButton:SetSize(120, 24)
    previewButton:SetPoint("TOPLEFT", content, "TOPLEFT", 18, -642)
    previewButton:SetText("Preview sound")
    previewButton:SetScript("OnClick", function()
        local alerts = NS.db.mentionAlerts
        if PlaySound then
            PlaySound(alerts.soundKit or 3081, alerts.soundChannel or "Master")
        end
    end)

    RegisterSubcategory(panel, "mentionCategoryID")
end

function NS.OpenOptions()
    OpenCategory(NS.categoryID, NS.panel)
end

function NS.InitOptions()
    CreateHomePanel()

    if Settings and Settings.RegisterCanvasLayoutCategory then
        local category = Settings.RegisterCanvasLayoutCategory(NS.panel, NS.panel.name)
        Settings.RegisterAddOnCategory(category)
        NS.category = category
        NS.categoryID = category:GetID()
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(NS.panel)
    end

    CreateChatLayoutPanel()
    CreateChannelLabelsPanel()
    CreateMentionsPanel()
end
