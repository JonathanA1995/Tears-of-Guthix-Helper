TOG = TOG or {}

TOG.TICK_SECONDS = 0.6
TOG.STREAM_TIMER_DURATION_SECONDS = 7.2
TOG.CAPE_BONUS_SECONDS = 30
TOG.TOG_INTERFACE_ID = 4
TOG.TIME_LEFT_LABEL_ID = 6
TOG.COLLECTION_STATUS_LABEL_ID = 5
TOG.TOG_ARENA_CENTER_LEVEL = 2
TOG.TOG_ARENA_CENTER_X = 3258
TOG.TOG_ARENA_CENTER_Z = 9517
TOG.TOG_ARENA_RADIUS = 2
TOG.OVERLAY_ENABLED_KEY = "tog_overlay_enabled"
TOG.OVERLAY_ENABLED_DEFAULT = true
TOG.STREAM_HIGHLIGHT_MODE_KEY = "tog_stream_highlight_mode"
TOG.STREAM_HIGHLIGHT_OFF = 0
TOG.STREAM_HIGHLIGHT_COLLECTABLE = 1
TOG.STREAM_HIGHLIGHT_ALL = 2
TOG.STREAM_HIGHLIGHT_DEFAULT = TOG.STREAM_HIGHLIGHT_COLLECTABLE
TOG.STREAM_TIMER_TEXT_ENABLED_KEY = "tog_stream_timer_text_enabled"
TOG.STREAM_TIMER_TEXT_DEFAULT = false
TOG.LEGACY_STREAM_BOXES_ENABLED_KEY = "tog_stream_boxes_enabled"
TOG.BAD_WALL_SAFETY_KEY = "tog_bad_wall_examine_safety"
TOG.BAD_WALL_SAFETY_DEFAULT = true
TOG.OVERLAY_TITLE = "Tears of Guthix"
TOG.TIME_DISPLAY_SETTING_KEY = "tog_time_display_mode"
TOG.SKILL_BADGE_ENABLED_KEY = "tog_skill_badge_enabled"
TOG.SKILL_BADGE_ENABLED_DEFAULT = true
TOG.TOG_QUEST_CONFIG_ID = 81
TOG.TIME_DISPLAY_TIME = 0
TOG.TIME_DISPLAY_TICKS = 1
TOG.STAT_TO_ICON_ENUM_ID = 745

TOG.overlayEnabled = TOG.OVERLAY_ENABLED_DEFAULT
TOG.streamHighlightMode = TOG.STREAM_HIGHLIGHT_DEFAULT
TOG.streamTimerTextEnabled = TOG.STREAM_TIMER_TEXT_DEFAULT
TOG.badWallSafetyEnabled = TOG.BAD_WALL_SAFETY_DEFAULT
TOG.timeDisplayMode = TOG.TIME_DISPLAY_TIME
TOG.skillBadgeEnabled = TOG.SKILL_BADGE_ENABLED_DEFAULT

local overlaySettingOK, savedOverlaySetting = pcall(function()
    return PersistentDB:GetBool(TOG.OVERLAY_ENABLED_KEY)
end)
if overlaySettingOK and savedOverlaySetting ~= nil then
    TOG.overlayEnabled = savedOverlaySetting
end

local streamModeSettingOK, savedStreamHighlightMode = pcall(function()
    return PersistentDB:GetInt(TOG.STREAM_HIGHLIGHT_MODE_KEY)
end)
if streamModeSettingOK and (savedStreamHighlightMode == TOG.STREAM_HIGHLIGHT_OFF
    or savedStreamHighlightMode == TOG.STREAM_HIGHLIGHT_COLLECTABLE
    or savedStreamHighlightMode == TOG.STREAM_HIGHLIGHT_ALL) then
    TOG.streamHighlightMode = savedStreamHighlightMode
else
    local legacyOK, legacyEnabled = pcall(function()
        return PersistentDB:GetBool(TOG.LEGACY_STREAM_BOXES_ENABLED_KEY)
    end)
    if legacyOK and legacyEnabled == false then
        TOG.streamHighlightMode = TOG.STREAM_HIGHLIGHT_OFF
    end
end

local streamTimerTextSettingOK, savedStreamTimerText = pcall(function()
    return PersistentDB:GetBool(TOG.STREAM_TIMER_TEXT_ENABLED_KEY)
end)
if streamTimerTextSettingOK and savedStreamTimerText ~= nil then
    TOG.streamTimerTextEnabled = savedStreamTimerText
end

local badWallSafetyOK, savedBadWallSafety = pcall(function()
    return PersistentDB:GetBool(TOG.BAD_WALL_SAFETY_KEY)
end)
if badWallSafetyOK and savedBadWallSafety ~= nil then
    TOG.badWallSafetyEnabled = savedBadWallSafety
end

local timeModeOK, savedTimeMode = pcall(function()
    return PersistentDB:GetInt(TOG.TIME_DISPLAY_SETTING_KEY)
end)
if timeModeOK and (savedTimeMode == TOG.TIME_DISPLAY_TIME or savedTimeMode == TOG.TIME_DISPLAY_TICKS) then
    TOG.timeDisplayMode = savedTimeMode
end

local skillBadgeSettingOK, savedSkillBadgeSetting = pcall(function()
    return PersistentDB:GetBool(TOG.SKILL_BADGE_ENABLED_KEY)
end)
if skillBadgeSettingOK and savedSkillBadgeSetting ~= nil then
    TOG.skillBadgeEnabled = savedSkillBadgeSetting
end

Event.SettingsLayerReady.Subscribe("tog_helper_overlay_setting", function(event)
    local check = ui.Check.new(event.component)
    check.stylesheetID = id.StyleSheet.DEFAULT
    check:SetPos(8, 8)
    check:SetSize(280, 32)
    check.label = "Show Tears of Guthix overlay"
    check.value = TOG.overlayEnabled
    check:Subscribe(ui.Hook.ONBUTTONPRESSED, "tog_helper_overlay_toggle", function(_, value)
        TOG.overlayEnabled = value == true or value == 1
        pcall(function()
            PersistentDB:SetBool(TOG.OVERLAY_ENABLED_KEY, TOG.overlayEnabled)
        end)
        if TOG.overlayPanel ~= nil then
            TOG.overlayPanel.hidden = not TOG.overlayEnabled or not TOG.lastTimerActive
        end
    end)

    local modeLabel = ui.Text.new(event.component)
    modeLabel:SetPos(8, 48)
    modeLabel:SetSize(220, 22)
    modeLabel.font = id.Font.MUSEO_SANS_15PT_REGULAR
    modeLabel.content = "Time left display"

    local modeDropdown = ui.List.new(event.component)
    modeDropdown.stylesheetID = id.StyleSheet.DEFAULT
    modeDropdown:SetPos(8, 72)
    modeDropdown:SetSize(220, 32)
    modeDropdown.dropdownMaxVisibleEntries = 2
    modeDropdown.entryHeight = 24
    modeDropdown:SetEntries({
        ["Time (1:23)"] = TOG.TIME_DISPLAY_TIME,
        ["Ticks (343 / 400 ticks)"] = TOG.TIME_DISPLAY_TICKS,
    }, TOG.timeDisplayMode)
    modeDropdown:Subscribe(ui.Hook.ONSELECTIONCHANGED, "tog_helper_time_display_mode", function(_, entryID, selectionType)
        if selectionType ~= ui.SelectionChangeEvent.SELECTED then
            return
        end
        if entryID == TOG.TIME_DISPLAY_TIME or entryID == TOG.TIME_DISPLAY_TICKS then
            TOG.timeDisplayMode = entryID
            pcall(function()
                PersistentDB:SetInt(TOG.TIME_DISPLAY_SETTING_KEY, TOG.timeDisplayMode)
            end)
        end
    end)

    local safetyCheck = ui.Check.new(event.component)
    safetyCheck.stylesheetID = id.StyleSheet.DEFAULT
    safetyCheck:SetPos(8, 108)
    safetyCheck:SetSize(300, 32)
    safetyCheck.label = "Green walls: make Examine the default (safe)"
    safetyCheck.value = TOG.badWallSafetyEnabled
    safetyCheck:Subscribe(ui.Hook.ONBUTTONPRESSED, "tog_helper_bad_wall_safety_toggle", function(_, value)
        TOG.badWallSafetyEnabled = value == true or value == 1
        pcall(function()
            PersistentDB:SetBool(TOG.BAD_WALL_SAFETY_KEY, TOG.badWallSafetyEnabled)
        end)
    end)

    local streamModeLabel = ui.Text.new(event.component)
    streamModeLabel:SetPos(8, 144)
    streamModeLabel:SetSize(220, 22)
    streamModeLabel.font = id.Font.MUSEO_SANS_15PT_REGULAR
    streamModeLabel.content = "Stream highlights"

    local streamModeDropdown = ui.List.new(event.component)
    streamModeDropdown.stylesheetID = id.StyleSheet.DEFAULT
    streamModeDropdown:SetPos(8, 168)
    streamModeDropdown:SetSize(300, 32)
    streamModeDropdown.dropdownMaxVisibleEntries = 3
    streamModeDropdown.entryHeight = 24
    streamModeDropdown:SetEntries({
        ["Off"] = TOG.STREAM_HIGHLIGHT_OFF,
        ["Collectable only (blue)"] = TOG.STREAM_HIGHLIGHT_COLLECTABLE,
        ["All streams (blue + red)"] = TOG.STREAM_HIGHLIGHT_ALL,
    }, TOG.streamHighlightMode)
    streamModeDropdown:Subscribe(ui.Hook.ONSELECTIONCHANGED, "tog_helper_stream_highlight_mode", function(_, entryID, selectionType)
        if selectionType ~= ui.SelectionChangeEvent.SELECTED then
            return
        end
        if entryID == TOG.STREAM_HIGHLIGHT_OFF or entryID == TOG.STREAM_HIGHLIGHT_COLLECTABLE
            or entryID == TOG.STREAM_HIGHLIGHT_ALL then
            TOG.streamHighlightMode = entryID
            pcall(function()
                PersistentDB:SetInt(TOG.STREAM_HIGHLIGHT_MODE_KEY, TOG.streamHighlightMode)
            end)
        end
        if TOG.streamHighlightMode == TOG.STREAM_HIGHLIGHT_OFF then
            TOG.clearStreamShapes()
            TOG.hideStreamTimerOverlays()
        end
    end)

    local streamTimerCheck = ui.Check.new(event.component)
    streamTimerCheck.stylesheetID = id.StyleSheet.DEFAULT
    streamTimerCheck:SetPos(8, 208)
    streamTimerCheck:SetSize(300, 32)
    streamTimerCheck.label = "Show stream timer (seconds / RNG)"
    streamTimerCheck.value = TOG.streamTimerTextEnabled
    streamTimerCheck:Subscribe(ui.Hook.ONBUTTONPRESSED, "tog_helper_stream_timer_text_toggle", function(_, value)
        TOG.streamTimerTextEnabled = value == true or value == 1
        pcall(function()
            PersistentDB:SetBool(TOG.STREAM_TIMER_TEXT_ENABLED_KEY, TOG.streamTimerTextEnabled)
        end)
        if not TOG.streamTimerTextEnabled then
            for _, label in pairs(TOG.streamTimerLabels) do
                pcall(function() label.hidden = true end)
            end
        end
    end)

    local skillBadgeCheck = ui.Check.new(event.component)
    skillBadgeCheck.stylesheetID = id.StyleSheet.DEFAULT
    skillBadgeCheck:SetPos(8, 244)
    skillBadgeCheck:SetSize(300, 32)
    skillBadgeCheck.label = "Show XP skill badge"
    skillBadgeCheck.value = TOG.skillBadgeEnabled
    skillBadgeCheck:Subscribe(ui.Hook.ONBUTTONPRESSED, "tog_helper_skill_badge_toggle", function(_, value)
        TOG.skillBadgeEnabled = value == true or value == 1
        pcall(function()
            PersistentDB:SetBool(TOG.SKILL_BADGE_ENABLED_KEY, TOG.skillBadgeEnabled)
        end)
        TOG.updateSkillTabMarkers()
    end)

    pcall(function()
        event.component:SetScrollSize(320, 284)
    end)
end)

return TOG
