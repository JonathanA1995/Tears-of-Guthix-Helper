local SKILL_STATS_ROW = {
    [SkillType.ATTACK] = 0,
    [SkillType.HITPOINTS] = 1,
    [SkillType.MINING] = 2,
    [SkillType.STRENGTH] = 3,
    [SkillType.AGILITY] = 4,
    [SkillType.SMITHING] = 5,
    [SkillType.DEFENCE] = 6,
    [SkillType.HERBLORE] = 7,
    [SkillType.FISHING] = 8,
    [SkillType.RANGED] = 9,
    [SkillType.THIEVING] = 10,
    [SkillType.COOKING] = 11,
    [SkillType.PRAYER] = 12,
    [SkillType.CRAFTING] = 13,
    [SkillType.FIREMAKING] = 14,
    [SkillType.MAGIC] = 15,
    [SkillType.FLETCHING] = 16,
    [SkillType.WOODCUTTING] = 17,
    [SkillType.RUNECRAFTING] = 18,
    [SkillType.SLAYER] = 19,
    [SkillType.FARMING] = 20,
    [SkillType.CONSTRUCTION] = 21,
    [SkillType.HUNTER] = 22,
    [SkillType.SUMMONING] = 23,
    [SkillType.DUNGEONEERING] = 24,
    [SkillType.DIVINATION] = 25,
    [SkillType.INVENTION] = 26,
    [SkillType.ARCHAEOLOGY] = 27,
    [SkillType.NECROMANCY] = 28,
}

TOG.skillTabMarkers = TOG.skillTabMarkers or {}

local SKILL_TAB_LAYOUTS = {
    { interfaceID = 320, backgroundID = 4 },
    { interfaceID = 1466, backgroundID = 2 },
}

local function setSkillMarker(marker, root, background)
    local ok, x, y, width, visible = pcall(function()
        local rootPosition = root.xyGlobal
        local boxPosition = background.xyGlobal
        return boxPosition.x - rootPosition.x,
            boxPosition.y - rootPosition.y,
            background.width,
            background.visibleGlobal
    end)
    if not ok then
        marker.hidden = true
        return false
    end

    marker:SetPos(x + width - 18, y - 0)
    marker:SetSize(18, 18)
    marker.hidden = visible ~= true
    return visible == true
end

function TOG.updateSkillTabMarkers()
    local visibleMarkers = {}
    local questComplete = TOG.hasCompletedQuest(TOG.TOG_QUEST_CONFIG_ID)
    local candidates = TOG.skillBadgeEnabled and questComplete and (TOG.currentXPSkills or {}) or {}
    for _, layout in ipairs(SKILL_TAB_LAYOUTS) do
        local interface = ui.Interfaces:GetInterface(layout.interfaceID)
        if interface ~= nil then
            local root = interface:GetComponent(0)
            if root ~= nil then
                for _, skill in ipairs(candidates) do
                    local rowID = SKILL_STATS_ROW[skill]
                    if rowID ~= nil then
                        local background = interface:GetComponent(layout.backgroundID, 0, rowID)
                        if background ~= nil then
                            local key = tostring(layout.interfaceID) .. ":" .. tostring(skill)
                            local marker = TOG.skillTabMarkers[key]
                            if marker == nil then
                                marker = TOG.createResourceSprite(root, "xp_badge", 0, 0)
                                if marker ~= nil then
                                    TOG.skillTabMarkers[key] = marker
                                    pcall(function()
                                        marker:MoveToFront()
                                    end)
                                end
                            end
                            if marker ~= nil then
                                if setSkillMarker(marker, root, background) then
                                    visibleMarkers[key] = true
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    for key, marker in pairs(TOG.skillTabMarkers) do
        if not visibleMarkers[key] then
            pcall(function()
                marker.hidden = true
            end)
        end
    end
end

function TOG.createResourceSprite(parent, resourceName, x, y)
    local ok, sprite = pcall(function()
        local component = ui.Sprite.new(parent)
        component:SetPos(x, y)
        component:SetSize(22, 18)

        local resource = Plugin.resources[resourceName]
        if resource ~= nil then
            pcall(function()
                resource:Load()
            end)
            pcall(function()
                component.sprite = resource
            end)
        end
        return component
    end)
    return ok and sprite or nil
end

function TOG.createOverlay()
    local parent = ui.Interfaces:GetComponent(id.Component.TOPLEVEL_V2__PLUGIN_BUILD_LAYER_TOP)
    if parent == nil then
        return
    end
    TOG.streamTimerParent = parent

    TOG.overlayPanel = ui.GroupBox.new(parent)
    TOG.overlayPanel.stylesheetID = id.StyleSheet.DEFAULT
    TOG.overlayPanel:SetHeaderLayout(0, 0, 0, 0, 0)
    TOG.overlayPanel:SetPos(24, 96)
    TOG.overlayPanel:SetSize(284, 108)
    TOG.overlayPanel.hidden = true

    local title = ui.Text.new(TOG.overlayPanel)
    title:SetPos(8, 5)
    title:SetSize(268, 20)
    title.font = id.Font.MUSEO_SANS_15PT_REGULAR
    title.content = TOG.OVERLAY_TITLE
    title:AlignTo(ui.AlignMode.CENTRE)

    TOG.overlayTimerIcon = TOG.createResourceSprite(TOG.overlayPanel, "timers", 8, 29)

    TOG.overlayTimeLabel = ui.Text.new(TOG.overlayPanel)
    TOG.overlayTimeLabel:SetPos(36, 29)
    TOG.overlayTimeLabel:SetSize(62, 18)
    TOG.overlayTimeLabel.font = id.Font.MUSEO_SANS_15PT_REGULAR
    TOG.overlayTimeLabel.content = "Time left:"
    TOG.overlayTimeLabel.colour = Vector4.new(0.92, 0.78, 0.55, 1.0)

    TOG.overlayTimeText = ui.Text.new(TOG.overlayPanel)
    TOG.overlayTimeText:SetPos(118, 29)
    TOG.overlayTimeText:SetSize(158, 18)
    TOG.overlayTimeText.font = id.Font.MUSEO_SANS_15PT_REGULAR

    TOG.overlayTearsIcon = TOG.createResourceSprite(TOG.overlayPanel, "tears", 8, 51)

    TOG.overlayTearsLabel = ui.Text.new(TOG.overlayPanel)
    TOG.overlayTearsLabel:SetPos(36, 51)
    TOG.overlayTearsLabel:SetSize(42, 18)
    TOG.overlayTearsLabel.font = id.Font.MUSEO_SANS_15PT_REGULAR
    TOG.overlayTearsLabel.content = "Tears:"
    TOG.overlayTearsLabel.colour = Vector4.new(0.92, 0.78, 0.55, 1.0)

    TOG.overlayTearsValue = ui.Text.new(TOG.overlayPanel)
    TOG.overlayTearsValue:SetPos(96, 51)
    TOG.overlayTearsValue:SetSize(180, 18)
    TOG.overlayTearsValue.font = id.Font.MUSEO_SANS_15PT_REGULAR
    TOG.overlayTearsValue.colour = Vector4.new(1.0, 1.0, 1.0, 1.0)

    TOG.overlayXPLabel = ui.Text.new(TOG.overlayPanel)
    TOG.overlayXPLabel:SetPos(8, 75)
    TOG.overlayXPLabel:SetSize(24, 18)
    TOG.overlayXPLabel.font = id.Font.MUSEO_SANS_15PT_REGULAR
    TOG.overlayXPLabel.content = "XP:"
    TOG.overlayXPLabel.colour = Vector4.new(0.92, 0.78, 0.55, 1.0)

    TOG.overlayXPValue = ui.Text.new(TOG.overlayPanel)
    TOG.overlayXPValue:SetPos(34, 75)
    TOG.overlayXPValue:SetSize(242, 18)
    TOG.overlayXPValue.font = id.Font.MUSEO_SANS_15PT_REGULAR
    TOG.overlayXPValue.colour = Vector4.new(1.0, 1.0, 1.0, 1.0)

    for index = 1, 3 do
        local x = 8 + (index - 1) * 14
        local ok, icon = pcall(function()
            local component = ui.Sprite.new(TOG.overlayPanel)
            component:SetPos(x, 74)
            component:SetSize(20, 20)
            component.hidden = true
            return component
        end)
        TOG.overlaySkillIcons[index] = ok and icon or nil
    end

end

function TOG.updateOverlay(isCollecting)
    if TOG.overlayPanel == nil then
        local ok = pcall(TOG.createOverlay)
        if not ok or TOG.overlayPanel == nil then
            return
        end
    end

    TOG.overlayPanel.hidden = not TOG.overlayEnabled or not isCollecting
    if TOG.overlayPanel.hidden then
        return
    end

    local timeColour = TOG.getTimeLeftColour()
    TOG.overlayTimeText.content = TOG.formatTimeLeft()
    TOG.overlayTimeText.colour = timeColour

    local tears = TOG.getRunTearCount(tonumber(TOG.readNamedVariable("TOG_TEARS_COLLECTED")))
    local expectedTears = TOG.totalTicks and math.ceil(TOG.totalTicks * TOG.TICK_SECONDS) or nil
    TOG.overlayTearsValue.content = string.format("%s / ~%s", tears and tostring(tears) or "--", tostring(expectedTears or "--"))

    local displayedIconCount = 0
    for index = 1, 3 do
        local skill = TOG.activeXPSkills and TOG.activeXPSkills[index] or nil
        local icon = TOG.overlaySkillIcons[index]
        if icon ~= nil then
            if skill ~= nil then
                local sprite = TOG.getSkillSprite(skill)
                local spriteOK = sprite ~= nil and pcall(function()
                    icon.sprite = sprite
                end)
                icon.hidden = not spriteOK
                if spriteOK then
                    displayedIconCount = index
                end
            else
                icon.hidden = true
            end
        end
    end
    local xpLabelX = displayedIconCount > 0 and (18 + displayedIconCount * 14 + 4) or 18
    TOG.overlayXPLabel:SetPos(xpLabelX, 75)
    TOG.overlayXPValue:SetPos(xpLabelX + 26, 75)
    TOG.overlayXPValue:SetSize(276 - xpLabelX - 26, 18)

    if tears ~= nil and TOG.activeXPPerTear ~= nil and TOG.totalTicks ~= nil then
        local earnedXP = math.max(0, tears) * TOG.activeXPPerTear
        local elapsedTicks = math.max(0, TOG.totalTicks - (TOG.remainingTicks or TOG.totalTicks))
        local elapsedSeconds = elapsedTicks * TOG.TICK_SECONDS
        local remainingSeconds = math.max(0, TOG.remainingTicks or 0) * TOG.TICK_SECONDS
        if elapsedSeconds >= 10 then
            local projectedTears = math.floor(tears + (tears / elapsedSeconds) * remainingSeconds + 0.5)
            local projectedXP = projectedTears * TOG.activeXPPerTear
            TOG.overlayXPValue.content = string.format("%s / ~%s", TOG.formatXP(earnedXP), TOG.formatXP(projectedXP))
        else
            TOG.overlayXPValue.content = string.format("%s / estimating", TOG.formatXP(earnedXP))
        end
    else
        TOG.overlayXPValue.content = "-- / --"
    end
end
