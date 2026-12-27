local _, NS = ...

local ADDON_ICON = "Interface\\Icons\\INV_Misc_Note_01"

local ALERT_SOUND_CHOICES = {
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


-- Shared options-page styling used throughout the addon.
local function CreateOptionsHeader(parent, titleText, subtitleText)
    local accent = parent:CreateTexture(nil, "ARTWORK")
    accent:SetTexture("Interface\\Buttons\\WHITE8X8")
    accent:SetVertexColor(0.20, 0.62, 0.92, 1)
    accent:SetSize(3, 38)
    accent:SetPoint("TOPLEFT", parent, "TOPLEFT", 17, -17)

    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(30, 30)
    icon:SetTexture(ADDON_ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon:SetPoint("LEFT", accent, "RIGHT", 10, 0)

    local title = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("LEFT", icon, "RIGHT", 10, 0)
    title:SetText(titleText)
    title:SetTextColor(1, 0.82, 0.35)

    local subtitle = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", icon, "BOTTOMLEFT", 0, -6)
    subtitle:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -12, -36)
    subtitle:SetJustifyH("LEFT")
    subtitle:SetWordWrap(true)
    subtitle:SetText(subtitleText or "")

    return 72
end

local function CreateOptionsCard(parent, titleText, descriptionText, topOffset, height)
    local card = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    card:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, -topOffset)
    card:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -18, -topOffset)
    card:SetHeight(height)
    card:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = false,
        edgeSize = 12,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    card:SetBackdropColor(0.025, 0.035, 0.055, 0.92)
    card:SetBackdropBorderColor(0.24, 0.34, 0.46, 0.85)

    local accent = card:CreateTexture(nil, "ARTWORK")
    accent:SetTexture("Interface\\Buttons\\WHITE8X8")
    accent:SetVertexColor(0.20, 0.62, 0.92, 0.9)
    accent:SetSize(2, 22)
    accent:SetPoint("TOPLEFT", card, "TOPLEFT", 13, -11)

    local heading = card:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    heading:SetPoint("LEFT", accent, "RIGHT", 8, 0)
    heading:SetText(titleText)
    heading:SetTextColor(0.55, 0.78, 1)

    if descriptionText and descriptionText ~= "" then
        local description = card:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        description:SetPoint("TOPLEFT", card, "TOPLEFT", 18, -36)
        description:SetPoint("TOPRIGHT", card, "TOPRIGHT", -16, -36)
        description:SetJustifyH("LEFT")
        description:SetWordWrap(true)
        description:SetText(descriptionText)
    end

    local divider = card:CreateTexture(nil, "ARTWORK")
    divider:SetTexture("Interface\\Buttons\\WHITE8X8")
    divider:SetVertexColor(0.24, 0.34, 0.46, 0.55)
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT", card, "TOPLEFT", 16, -51)
    divider:SetPoint("TOPRIGHT", card, "TOPRIGHT", -16, -51)

    return card
end

local function CreateScrollableOptionsPanel(panel, contentHeight)
    local scrollFrame = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, -6)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -30, 6)
    scrollFrame:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(640, contentHeight)
    content:SetPoint("TOPLEFT", scrollFrame, "TOPLEFT", 0, 0)
    scrollFrame:SetScrollChild(content)

    local function UpdateContentWidth(self, width)
        local availableWidth = width or self:GetWidth()
        if availableWidth and availableWidth > 200 then
            content:SetWidth(availableWidth - 8)
        end
    end

    scrollFrame:HookScript("OnSizeChanged", UpdateContentWidth)
    UpdateContentWidth(scrollFrame, scrollFrame:GetWidth())

    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local current = self:GetVerticalScroll() or 0
        local maxScroll = self:GetVerticalScrollRange()
        if not maxScroll then
            maxScroll = math.max(0, content:GetHeight() - self:GetHeight())
        end
        local step = math.max(60, self:GetHeight() * 0.25)
        self:SetVerticalScroll(math.max(0, math.min(maxScroll, current - (delta * step))))
    end)

    panel.optionsScrollFrame = scrollFrame
    panel.optionsContent = content
    return content
end

local function CreateOptionsCheckbox(parent, labelText, initialValue, onChanged)
    local checkbox = CreateFrame("CheckButton", nil, parent, "InterfaceOptionsCheckButtonTemplate")
    checkbox:SetSize(26, 26)
    checkbox.Text:SetFontObject("GameFontHighlight")
    checkbox.Text:SetText(labelText)
    checkbox:SetChecked(initialValue and true or false)
    checkbox:SetScript("OnClick", function(self)
        onChanged(self:GetChecked())
    end)
    return checkbox
end

local function CreateOptionsButton(parent, labelText, width, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width or 110, 26)
    button:SetText(labelText)
    button:SetScript("OnClick", onClick)
    return button
end

local function CreateSlider(parent, labelText, y, minimum, maximum, step, getter, setter, suffix)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, y)
    label:SetText(labelText)

    local valueText = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    valueText:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -18, y)
    valueText:SetJustifyH("RIGHT")

    local slider = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, y - 25)
    slider:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -18, y - 25)
    slider:SetHeight(16)
    slider:SetMinMaxValues(minimum, maximum)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then
        slider:SetObeyStepOnDrag(true)
    end

    local function SnapValue(value)
        local snapped = minimum + math.floor(((value - minimum) / step) + 0.5) * step
        return math.max(minimum, math.min(maximum, snapped))
    end

    local function FormatValue(value)
        local formatted = string.format("%.0f", value)
        if suffix and suffix ~= "" then
            formatted = formatted .. " " .. suffix
        end
        return formatted
    end

    local initialValue = SnapValue(tonumber(getter()) or minimum)
    slider:SetValue(initialValue)
    valueText:SetText(FormatValue(initialValue))
    if slider.Low then slider.Low:SetText(FormatValue(minimum)) end
    if slider.High then slider.High:SetText(FormatValue(maximum)) end

    slider:SetScript("OnValueChanged", function(_, value)
        local snapped = SnapValue(value)
        valueText:SetText(FormatValue(snapped))
        setter(snapped)
    end)

    return slider
end

local function CreateDropdown(parent, labelText, y, choices, getter, setter, width)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, y)
    label:SetText(labelText)

    local dropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    dropdown:SetPoint("TOPLEFT", parent, "TOPLEFT", 176, y + 5)
    UIDropDownMenu_SetWidth(dropdown, width or 170)
    UIDropDownMenu_JustifyText(dropdown, "LEFT")

    local function FindChoice(value)
        for _, choice in ipairs(choices) do
            if choice.value == value then
                return choice
            end
        end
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

local function CreateNavigationButton(parent, y, label, description, categoryIDField, targetPanelField)
    local button = CreateOptionsButton(parent, label, 190, function()
        OpenCategory(NS[categoryIDField], NS[targetPanelField])
    end)
    button:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, y)

    local hint = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("LEFT", button, "RIGHT", 14, 0)
    hint:SetWidth(340)
    hint:SetJustifyH("LEFT")
    hint:SetWordWrap(true)
    hint:SetText(description)

    return button
end

local function CreateHomePanel()
    local panel = CreateFrame("Frame")
    panel.name = "Forever Better Chat"
    NS.panel = panel

    CreateOptionsHeader(
        panel,
        "Forever Better Chat",
        "Improve chat readability and control how mentions are suggested and announced. Select a section below or use the Settings sidebar."
    )

    local navigation = CreateOptionsCard(
        panel,
        "CHAT SETTINGS",
        "Configure chat layout, channel labels, per-tab notifications, and mentions.",
        88,
        300
    )

    CreateNavigationButton(
        navigation, -70, "Chat Layout",
        "Position the chat input box and adjust its size and font.",
        "layoutCategoryID", "layoutPanel"
    )
    CreateNavigationButton(
        navigation, -124, "Channel Labels",
        "Shorten built-in chat labels and customize world-channel abbreviations.",
        "channelCategoryID", "channelPanel"
    )
    CreateNavigationButton(
        navigation, -178, "Chat Notifications",
        "Choose which chat windows flash or play a sound when they receive new messages.",
        "chatNotificationsCategoryID", "chatNotificationsPanel"
    )
    CreateNavigationButton(
        navigation, -232, "Mentions",
        "Configure @mention autocomplete and character-name alert behavior.",
        "mentionCategoryID", "mentionPanel"
    )

    panel:SetHeight(430)
    return panel
end

local function CreateChatLayoutPanel()
    local panel = CreateFrame("Frame")
    panel.name = "Chat Layout"
    NS.layoutPanel = panel
    local content = CreateScrollableOptionsPanel(panel, 1280)

    CreateOptionsHeader(content, "Chat Layout", "Control the placement and appearance of the chat input box.")

    local placement = CreateOptionsCard(
        content,
        "POSITION & ALIGNMENT",
        "Choose the anchor point for the chat input box. Center offsets are measured from the middle of the screen.",
        88,
        320
    )

    local positionChoices = {
        { label = "Below chat frame", value = "CHAT_BOTTOM" },
        { label = "Above chat tabs", value = "CHAT_TOP" },
        { label = "Center of screen", value = "SCREEN_CENTER" },
    }

    CreateDropdown(
        placement,
        "Position anchor:",
        -72,
        positionChoices,
        function()
            return NS.db.editBoxAnchor or (NS.db.editBoxOnTop and "CHAT_TOP" or "CHAT_BOTTOM")
        end,
        function(value)
            NS.db.editBoxAnchor = value
            -- Keep the legacy setting synchronized for older configurations.
            NS.db.editBoxOnTop = value == "CHAT_TOP"
            NS.ApplyEditBoxPosition()
        end,
        190
    )

    CreateSlider(
        placement,
        "Gap above chat tabs",
        -126,
        0,
        100,
        1,
        function() return NS.db.editBoxVerticalOffset end,
        function(value)
            NS.db.editBoxVerticalOffset = value
            NS.ApplyEditBoxPosition()
        end,
        "px"
    )

    CreateSlider(
        placement,
        "Center horizontal offset",
        -190,
        -800,
        800,
        5,
        function() return NS.db.editBoxCenterXOffset end,
        function(value)
            NS.db.editBoxCenterXOffset = value
            NS.ApplyEditBoxPosition()
        end,
        "px"
    )

    CreateSlider(
        placement,
        "Center vertical offset",
        -254,
        -500,
        500,
        5,
        function() return NS.db.editBoxCenterYOffset end,
        function(value)
            NS.db.editBoxCenterYOffset = value
            NS.ApplyEditBoxPosition()
        end,
        "px"
    )

    local appearance = CreateOptionsCard(
        content,
        "SIZE & TYPOGRAPHY",
        "Adjust the input box height, message text size, and channel-header text size independently.",
        440,
        250
    )

    CreateSlider(
        appearance,
        "Edit box height",
        -68,
        32,
        60,
        2,
        function() return NS.db.editBoxHeight end,
        function(value)
            NS.db.editBoxHeight = value
            NS.ApplyEditBoxAppearance()
        end,
        "px"
    )

    CreateSlider(
        appearance,
        "Edit box font size",
        -132,
        14,
        44,
        2,
        function() return NS.db.editBoxFontSize end,
        function(value)
            NS.db.editBoxFontSize = value
            NS.ApplyEditBoxAppearance()
        end,
        "px"
    )

    CreateSlider(
        appearance,
        "Channel header font size",
        -196,
        10,
        44,
        2,
        function() return NS.db.editBoxHeaderFontSize end,
        function(value)
            NS.db.editBoxHeaderFontSize = value
            NS.ApplyEditBoxAppearance()
        end,
        "px"
    )

    local preview = CreateOptionsCard(
        content,
        "RECENT MESSAGE PREVIEW",
        "Show recent messages beneath the input when its position anchor is Center of screen. Message history is kept in memory for this session only.",
        710,
        430
    )

    local previewEnabled = CreateOptionsCheckbox(
        preview,
        "Show recent message preview",
        NS.db.messagePreview.enabled,
        function(value)
            NS.db.messagePreview.enabled = value
            if NS.RefreshChatMessagePreview then
                NS.RefreshChatMessagePreview(nil, true)
            end
        end
    )
    previewEnabled:SetPoint("TOPLEFT", preview, "TOPLEFT", 14, -66)

    CreateSlider(
        preview,
        "Messages to display",
        -104,
        0,
        5,
        1,
        function() return NS.db.messagePreview.maxMessages end,
        function(value)
            NS.db.messagePreview.maxMessages = value
            if NS.RefreshChatMessagePreview then
                NS.RefreshChatMessagePreview(nil, true)
            end
        end,
        "messages"
    )

    local chatTypesHeading = preview:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    chatTypesHeading:SetPoint("TOPLEFT", preview, "TOPLEFT", 18, -153)
    chatTypesHeading:SetText("CHAT TYPES")

    local previewChatTypes = {
        { key = "WHISPER", label = "Whispers" },
        { key = "PARTY", label = "Party" },
        { key = "INSTANCE_CHAT", label = "Instance" },
        { key = "RAID", label = "Raid" },
        { key = "RAID_WARNING", label = "Raid warning" },
        { key = "GUILD", label = "Guild" },
        { key = "OFFICER", label = "Officer" },
        { key = "BATTLEGROUND", label = "Battleground" },
        { key = "SAY", label = "Say" },
        { key = "YELL", label = "Yell" },
        { key = "EMOTE", label = "Emote" },
    }

    local typeRows = math.ceil(#previewChatTypes / 2)
    for index, option in ipairs(previewChatTypes) do
        local key = option.key
        local row = math.floor((index - 1) / 2)
        local column = (index - 1) % 2
        local checkbox = CreateOptionsCheckbox(
            preview,
            option.label,
            NS.db.messagePreview.chatTypes[key],
            function(value)
                NS.db.messagePreview.chatTypes[key] = value
                if NS.RefreshChatMessagePreview then
                    NS.RefreshChatMessagePreview(nil, true)
                end
            end
        )
        checkbox:SetWidth(270)
        checkbox:SetPoint(
            "TOPLEFT",
            preview,
            "TOPLEFT",
            18 + (column * 290),
            -174 - (row * 28)
        )
    end

    local channelHeadingY = -174 - (typeRows * 28) - 10
    local channelsHeading = preview:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    channelsHeading:SetPoint("TOPLEFT", preview, "TOPLEFT", 18, channelHeadingY)
    channelsHeading:SetText("JOINED CHANNELS")

    local channelsHint = preview:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    channelsHint:SetPoint("TOPLEFT", preview, "TOPLEFT", 18, channelHeadingY - 19)
    channelsHint:SetText("Each channel is off by default. Enable only the channels you want to preview.")

    local channelStartY = channelHeadingY - 43
    local channelCheckboxes = {}
    local function RefreshPreviewChannelOptions()
        local channels = NS.GetJoinedChatPreviewChannels and NS.GetJoinedChatPreviewChannels() or {}
        local visibleKeys = {}

        for index, channel in ipairs(channels) do
            local channelKey = channel.key
            visibleKeys[channelKey] = true

            local checkbox = channelCheckboxes[channelKey]
            if not checkbox then
                checkbox = CreateOptionsCheckbox(
                    preview,
                    channel.label,
                    NS.db.messagePreview.channels[channelKey] == true,
                    function(value)
                        NS.db.messagePreview.channels[channelKey] = value
                        if NS.RefreshChatMessagePreview then
                            NS.RefreshChatMessagePreview(nil, true)
                        end
                    end
                )
                checkbox:SetWidth(270)
                channelCheckboxes[channelKey] = checkbox
            end

            checkbox.Text:SetText(channel.label)
            checkbox:SetChecked(NS.db.messagePreview.channels[channelKey] == true)

            local row = math.floor((index - 1) / 2)
            local column = (index - 1) % 2
            checkbox:ClearAllPoints()
            checkbox:SetPoint(
                "TOPLEFT",
                preview,
                "TOPLEFT",
                18 + (column * 290),
                channelStartY - (row * 28)
            )
            checkbox:Show()
        end

        for channelKey, checkbox in pairs(channelCheckboxes) do
            if not visibleKeys[channelKey] then
                checkbox:Hide()
            end
        end

        local channelRows = math.max(1, math.ceil(#channels / 2))
        local cardHeight = 430 + ((channelRows - 1) * 28)
        preview:SetHeight(cardHeight)
        content:SetHeight(math.max(740, 710 + cardHeight + 40))

        if #channels == 0 then
            channelsHint:SetText("No joined channels found. Join a channel to configure its preview.")
        else
            channelsHint:SetText("Each channel is off by default. Enable only the channels you want to preview.")
        end
    end

    panel:HookScript("OnShow", RefreshPreviewChannelOptions)

    local channelWatcher = CreateFrame("Frame")
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "UPDATE_CHAT_WINDOWS", "CHANNEL_UI_UPDATE", "CHAT_MSG_CHANNEL_NOTICE" }) do
        pcall(channelWatcher.RegisterEvent, channelWatcher, event)
    end
    channelWatcher:SetScript("OnEvent", RefreshPreviewChannelOptions)
    RefreshPreviewChannelOptions()

    RegisterSubcategory(panel, "layoutCategoryID")
end

local function CreateChannelLabelsPanel()
    local panel = CreateFrame("Frame")
    panel.name = "Channel Labels"
    NS.channelPanel = panel
    local content = CreateScrollableOptionsPanel(panel, 960)

    CreateOptionsHeader(content, "Channel Labels", "Choose how long channel names are displayed in the chat window.")

    local builtIn = CreateOptionsCard(
        content,
        "BUILT-IN CHANNELS",
        "Use compact labels for standard chat channels.",
        88,
        112
    )

    local builtInCheckbox = CreateOptionsCheckbox(
        builtIn,
        "Shorten built-in chat channel labels",
        NS.db.shortenChannels,
        function(value)
            NS.db.shortenChannels = value
            NS.ApplyChannelNames()
        end
    )
    builtInCheckbox:SetPoint("TOPLEFT", builtIn, "TOPLEFT", 18, -68)

    local world = CreateOptionsCard(
        content,
        "WORLD CHANNELS",
        "Shorten world-channel labels and show each shortened name in brackets. Optionally add a separate [number]: prefix.",
        222,
        188
    )

    local worldCheckbox = CreateOptionsCheckbox(
        world,
        "Shorten world channel labels",
        NS.db.shortenWorldChannels,
        function(value)
            NS.db.shortenWorldChannels = value
            NS.RefreshEditBoxHeaders()
        end
    )
    worldCheckbox:SetPoint("TOPLEFT", world, "TOPLEFT", 18, -68)

    local numberOnlyCheckbox = CreateOptionsCheckbox(
        world,
        "Use [number]: as the channel header",
        NS.db.editBoxShowChannelNumber,
        function(value)
            NS.db.editBoxShowChannelNumber = value
            NS.RefreshEditBoxHeaders()
        end
    )
    numberOnlyCheckbox:SetPoint("TOPLEFT", world, "TOPLEFT", 18, -106)

    local messageNumberPrefixCheckbox = CreateOptionsCheckbox(
        world,
        "Prefix incoming world-channel labels with [number]:",
        NS.db.worldChannelShowNumberPrefix,
        function(value)
            NS.db.worldChannelShowNumberPrefix = value
        end
    )
    messageNumberPrefixCheckbox:SetPoint("TOPLEFT", world, "TOPLEFT", 18, -144)

    local abbreviations = CreateOptionsCard(
        content,
        "WORLD-CHANNEL ABBREVIATIONS",
        "Choose the short label used for each world channel.",
        432,
        312
    )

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

    local y = -68
    for _, option in ipairs(worldChannelOptions) do
        local key = option.key
        CreateDropdown(
            abbreviations,
            option.label,
            y,
            option.choices,
            function() return NS.db.worldChannelNames[key] end,
            function(value) NS.db.worldChannelNames[key] = value end,
            170
        )
        y = y - 46
    end

    local tradeFormatting = CreateOptionsCard(
        content,
        "TRADE CHANNEL FORMATTING",
        "Examples: Trade (Services) - English 44 → [TrS-EN44]; Trade (Local) → [Tr-Local].",
        768,
        172
    )

    local includeTradeVariant = CreateOptionsCheckbox(
        tradeFormatting,
        "Append Trade subtype (Services → S; Local → Local)",
        NS.db.tradeChannelIncludeVariant,
        function(value)
            NS.db.tradeChannelIncludeVariant = value
        end
    )
    includeTradeVariant:SetPoint("TOPLEFT", tradeFormatting, "TOPLEFT", 18, -68)

    local includeTradeLanguageNumber = CreateOptionsCheckbox(
        tradeFormatting,
        "Append two-letter language code and channel number (English 44 → EN44)",
        NS.db.tradeChannelIncludeLanguageNumber,
        function(value)
            NS.db.tradeChannelIncludeLanguageNumber = value
        end
    )
    includeTradeLanguageNumber:SetPoint("TOPLEFT", tradeFormatting, "TOPLEFT", 18, -106)

    RegisterSubcategory(panel, "channelCategoryID")
end

local function ShowControlTooltip(owner, tooltipText)
    local tooltip = _G.GameTooltip
    if tooltip then
        tooltip:SetOwner(owner, "ANCHOR_TOP")
        tooltip:SetText(tooltipText)
        tooltip:Show()
    end
end

local function HideControlTooltip()
    local tooltip = _G.GameTooltip
    if tooltip then tooltip:Hide() end
end

local function CreateIconToggle(parent, iconPath, tooltipText, initialValue, onChanged)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(26, 26)

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("CENTER")
    icon:SetTexture(iconPath)

    local highlight = button:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    highlight:SetBlendMode("ADD")
    highlight:SetAllPoints(button)

    local function UpdateVisual()
        if button.value then
            icon:SetVertexColor(1, 0.82, 0.25, 1)
        else
            icon:SetVertexColor(0.48, 0.48, 0.48, 0.9)
        end
    end

    function button:SetValue(value)
        self.value = value and true or false
        UpdateVisual()
    end

    button:SetValue(initialValue)
    button:SetScript("OnClick", function(self)
        self:SetValue(not self.value)
        onChanged(self.value)
    end)
    button:SetScript("OnEnter", function(self)
        ShowControlTooltip(self, tooltipText)
    end)
    button:SetScript("OnLeave", HideControlTooltip)

    return button
end

local function CreateChatTabSoundDropdown(parent, getter, setter)
    local dropdown = CreateFrame("Frame", nil, parent, "UIDropDownMenuTemplate")
    dropdown:SetPoint("LEFT", parent, "LEFT", 205, 0)
    UIDropDownMenu_SetWidth(dropdown, 100)
    UIDropDownMenu_JustifyText(dropdown, "LEFT")

    local function FindChoice(value)
        for _, choice in ipairs(ALERT_SOUND_CHOICES) do
            if choice.value == value then return choice end
        end
    end

    UIDropDownMenu_Initialize(dropdown, function(_, level)
        for _, choice in ipairs(ALERT_SOUND_CHOICES) do
            local choiceValue = choice.value
            local choiceLabel = choice.label
            local info = UIDropDownMenu_CreateInfo()
            info.text = choiceLabel
            info.value = choiceValue
            info.checked = getter() == choiceValue
            info.func = function()
                setter(choiceValue)
                UIDropDownMenu_SetSelectedValue(dropdown, choiceValue)
                UIDropDownMenu_SetText(dropdown, choiceValue == ((SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081)
                    and "Default / Tell" or choiceLabel)
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)

    local currentValue = getter()
    local currentChoice = FindChoice(currentValue)
    UIDropDownMenu_SetSelectedValue(dropdown, currentValue)
    UIDropDownMenu_SetText(
        dropdown,
        currentValue == ((SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081)
            and "Default / Tell"
            or (currentChoice and currentChoice.label or tostring(currentValue or ""))
    )

    return dropdown
end

local function CreateChatNotificationsPanel()
    local function GetChatFrameName(chatFrame)
        return chatFrame and chatFrame.GetName and chatFrame:GetName()
    end
    local panel = CreateFrame("Frame")
    panel.name = "Chat Notifications"
    NS.chatNotificationsPanel = panel

    local content = CreateScrollableOptionsPanel(panel, 620)
    CreateOptionsHeader(
        content,
        "Chat Notifications",
        "Configure each chat window independently. Every tab starts with both notification options disabled."
    )

    local card = CreateOptionsCard(
        content,
        "CHAT WINDOWS",
        "Enable alerts per tab. Hover the icons for details; choose a sound and test it on the right.",
        88,
        360
    )

    local rows = {}
    local ROW_HEIGHT = 52
    local ROW_GAP = 2

    local function CreateChatWindowRow(chatFrame)
        local frameName = GetChatFrameName(chatFrame)
        local row = rows[frameName]
        if row then return row end

        row = CreateFrame("Frame", nil, card)
        row:SetHeight(ROW_HEIGHT)

        row.background = row:CreateTexture(nil, "BACKGROUND")
        row.background:SetTexture("Interface\\Buttons\\WHITE8X8")
        row.background:SetVertexColor(0.045, 0.065, 0.105, 0.42)
        row.background:SetPoint("TOPLEFT", row, "TOPLEFT", 1, -1)
        row.background:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -1, 1)

        row.label = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        row.label:SetPoint("LEFT", row, "LEFT", 10, 0)
        row.label:SetWidth(112)
        row.label:SetJustifyH("LEFT")
        row.label:SetWordWrap(false)

        row.flash = CreateIconToggle(
            row,
            "Interface\\Icons\\INV_Misc_Bell_01",
            "Flash this chat tab when it receives a new message.",
            false,
            function(value)
                local settings = NS.GetChatTabNotificationSettings(chatFrame)
                if settings then
                    settings.flash = value
                    if value then
                        settings.enabled = true
                    elseif not settings.sound then
                        settings.enabled = false
                    end
                end
            end
        )
        row.flash:SetPoint("LEFT", row, "LEFT", 130, 0)

        row.sound = CreateIconToggle(
            row,
            "Interface\\Icons\\INV_Misc_Horn_01",
            "Play a sound when this chat tab receives a new message.",
            false,
            function(value)
                local settings = NS.GetChatTabNotificationSettings(chatFrame)
                if settings then
                    settings.sound = value
                    if value then
                        settings.enabled = true
                    elseif not settings.flash then
                        settings.enabled = false
                    end
                end
            end
        )
        row.sound:SetPoint("LEFT", row, "LEFT", 166, 0)

        row.soundDropdown = CreateChatTabSoundDropdown(
            row,
            function()
                local settings = NS.GetChatTabNotificationSettings(chatFrame)
                return settings and settings.soundKit
            end,
            function(value)
                local settings = NS.GetChatTabNotificationSettings(chatFrame)
                if settings then settings.soundKit = value end
            end
        )

        row.preview = CreateOptionsButton(row, "Test", 60, function()
            local settings = NS.GetChatTabNotificationSettings(chatFrame)
            if settings and PlaySound then
                PlaySound(settings.soundKit or (SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081, "Master")
            end
        end)
        row.preview:SetSize(54, 22)
        row.preview:SetPoint("LEFT", row, "LEFT", 380, 0)
        row.preview:SetScript("OnEnter", function(self)
            ShowControlTooltip(self, "Play a preview of this tab's selected sound.")
        end)
        row.preview:SetScript("OnLeave", HideControlTooltip)

        row:Show()
        rows[frameName] = row
        return row
    end

    local function GetChatWindowLabel(chatFrame, index)
        local windowName
        local frameName = GetChatFrameName(chatFrame)
        local windowID = chatFrame.GetID and chatFrame:GetID()
        if not windowID then
            windowID = tonumber((frameName or ""):match("^ChatFrame(%d+)$"))
        end

        if windowID and FCF_GetChatWindowInfo then
            local configuredName = FCF_GetChatWindowInfo(windowID)
            if type(configuredName) == "string" and configuredName ~= "" then
                windowName = configuredName
            end
        end

        if not windowName then
            local tab = frameName and _G[frameName .. "Tab"]
            local tabText = tab and (tab.Text or tab.text)
            if tabText and tabText.GetText then
                local label = tabText:GetText()
                if type(label) == "string" and label ~= "" then
                    windowName = label
                end
            end
        end

        return windowName or string.format("Chat Window %d", windowID or index)
    end

    local function RefreshRows()
        local order = 0
        local visibleRows = {}

        NS.ForEachNotificationChatFrame(function(chatFrame)
            local frameName = GetChatFrameName(chatFrame)
            if frameName then
                order = order + 1
                local row = CreateChatWindowRow(chatFrame)
                visibleRows[frameName] = true

                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", card, "TOPLEFT", 14, -62 - ((order - 1) * (ROW_HEIGHT + ROW_GAP)))
                row:SetPoint("TOPRIGHT", card, "TOPRIGHT", -14, -62 - ((order - 1) * (ROW_HEIGHT + ROW_GAP)))
                row:SetHeight(ROW_HEIGHT)
                row.label:SetText(GetChatWindowLabel(chatFrame, order))

                local settings = NS.GetChatTabNotificationSettings(chatFrame)
                row.flash:SetValue(settings and settings.enabled and settings.flash or false)
                row.sound:SetValue(settings and settings.enabled and settings.sound or false)
                local soundKit = settings and settings.soundKit or (SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081
                local soundChoice
                for _, choice in ipairs(ALERT_SOUND_CHOICES) do
                    if choice.value == soundKit then soundChoice = choice; break end
                end
                UIDropDownMenu_SetSelectedValue(row.soundDropdown, soundKit)
                UIDropDownMenu_SetText(
                    row.soundDropdown,
                    soundKit == ((SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081)
                        and "Default / Tell"
                        or (soundChoice and soundChoice.label or "Default / Tell")
                )
                row:Show()
            end
        end)

        for frameName, row in pairs(rows) do
            if not visibleRows[frameName] then row:Hide() end
        end

        local cardHeight = 70 + (order * (ROW_HEIGHT + ROW_GAP))
        card:SetHeight(math.max(145, cardHeight))
        content:SetHeight(math.max(620, 210 + cardHeight))
    end

    NS.RefreshChatNotificationOptions = RefreshRows
    panel:HookScript("OnShow", RefreshRows)
    RefreshRows()

    local refreshEvents = CreateFrame("Frame")
    refreshEvents:RegisterEvent("UPDATE_CHAT_WINDOWS")
    refreshEvents:SetScript("OnEvent", RefreshRows)

    RegisterSubcategory(panel, "chatNotificationsCategoryID")
end

local function CreateMentionsPanel()
    local panel = CreateFrame("Frame")
    panel.name = "Mentions"
    NS.mentionPanel = panel
    local content = CreateScrollableOptionsPanel(panel, 830)

    CreateOptionsHeader(
        content,
        "Mentions",
        "Choose how @mentions are suggested, which channels are monitored, and how alerts are delivered."
    )

    local behavior = CreateOptionsCard(
        content,
        "MENTION BEHAVIOR",
        "Configure autocomplete and the conditions that trigger a notification.",
        88,
        248
    )

    local autocomplete = CreateOptionsCheckbox(
        behavior,
        "Enable @mention autocomplete",
        NS.db.mentionAutocomplete,
        function(value)
            NS.db.mentionAutocomplete = value
            if NS.ApplyMentionAutocomplete then
                NS.ApplyMentionAutocomplete()
            end
        end
    )
    autocomplete:SetPoint("TOPLEFT", behavior, "TOPLEFT", 18, -68)

    local alerts = CreateOptionsCheckbox(
        behavior,
        "Enable character-name alerts",
        NS.db.mentionAlerts.enabled,
        function(value) NS.db.mentionAlerts.enabled = value end
    )
    alerts:SetPoint("TOPLEFT", behavior, "TOPLEFT", 18, -106)

    local sound = CreateOptionsCheckbox(
        behavior,
        "Play a sound when I am mentioned",
        NS.db.mentionAlerts.sound,
        function(value) NS.db.mentionAlerts.sound = value end
    )
    sound:SetPoint("TOPLEFT", behavior, "TOPLEFT", 18, -144)

    local flash = CreateOptionsCheckbox(
        behavior,
        "Flash chat tabs that receive the mentioning message",
        NS.db.mentionAlerts.flashTabs,
        function(value) NS.db.mentionAlerts.flashTabs = value end
    )
    flash:SetPoint("TOPLEFT", behavior, "TOPLEFT", 18, -182)

    local bareName = CreateOptionsCheckbox(
        behavior,
        "Also alert when my character name appears without @",
        NS.db.mentionAlerts.alertOnBareName,
        function(value) NS.db.mentionAlerts.alertOnBareName = value end
    )
    bareName:SetPoint("TOPLEFT", behavior, "TOPLEFT", 18, -220)

    local channels = CreateOptionsCard(
        content,
        "MONITORED CHANNELS",
        "Select the chat channels that should trigger mention alerts.",
        360,
        176
    )

    local channelOptions = {
        { key = "PARTY", label = "Party" },
        { key = "INSTANCE", label = "Instance" },
        { key = "RAID", label = "Raid" },
        { key = "GUILD", label = "Guild and Officer" },
    }

    for index, option in ipairs(channelOptions) do
        local isRightColumn = index % 2 == 0
        local row = math.floor((index - 1) / 2)
        local checkbox = CreateOptionsCheckbox(
            channels,
            option.label,
            NS.db.mentionAlerts.alertChannels[option.key],
            function(value) NS.db.mentionAlerts.alertChannels[option.key] = value end
        )
        if isRightColumn then
            checkbox:SetPoint("TOPLEFT", channels, "TOP", 12, -70 - (row * 46))
        else
            checkbox:SetPoint("TOPLEFT", channels, "TOPLEFT", 18, -70 - (row * 46))
        end
    end


    local audio = CreateOptionsCard(
        content,
        "ALERT AUDIO",
        "Choose the mention sound, output channel, and preview the selected sound.",
        560,
        236
    )

    CreateDropdown(
        audio,
        "Mention sound:",
        -72,
        ALERT_SOUND_CHOICES,
        function() return NS.db.mentionAlerts.soundKit or 3081 end,
        function(value) NS.db.mentionAlerts.soundKit = value end,
        190
    )

    local soundChannelChoices = {
        { label = "Master", value = "Master" },
        { label = "Sound Effects (SFX)", value = "SFX" },
        { label = "Music", value = "Music" },
        { label = "Ambience", value = "Ambience" },
        { label = "Dialog", value = "Dialog" },
    }

    CreateDropdown(
        audio,
        "Output channel:",
        -126,
        soundChannelChoices,
        function() return NS.db.mentionAlerts.soundChannel or "Master" end,
        function(value) NS.db.mentionAlerts.soundChannel = value end,
        190
    )

    local previewButton = CreateOptionsButton(audio, "Preview sound", 125, function()
        local alertsDB = NS.db.mentionAlerts
        if PlaySound then
            PlaySound(alertsDB.soundKit or 3081, alertsDB.soundChannel or "Master")
        end
    end)
    previewButton:SetPoint("TOPLEFT", audio, "TOPLEFT", 18, -184)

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
    CreateChatNotificationsPanel()
    CreateMentionsPanel()
end
