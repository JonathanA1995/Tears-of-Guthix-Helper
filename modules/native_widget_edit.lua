function TOG.isWeepingWallEntry(entry)
    if entry == nil or entry.locData == nil or entry.locData.config == nil then
        return false
    end
    local configName = ""
    local configID = nil
    pcall(function()
        configName = string.upper(entry.locData.config.configName or "")
        configID = entry.locData.config.id
    end)
    return configID == 6660 or configID == 6661 or configID == 6662
        or configID == 6665 or configID == 6666 or configID == 78456
        or configName:find("WEEPINGWALL", 1, true) ~= nil
        or configName:find("WEEPING_WALL", 1, true) ~= nil
end

function TOG.isCollectFromEntry(entry)
    if not TOG.isWeepingWallEntry(entry) then
        return false
    end
    local verb = ""
    pcall(function()
        verb = string.upper(entry.verbText or "")
    end)
    return verb:find("COLLECT", 1, true) ~= nil
end

function TOG.isExamineEntry(entry)
    local verb = ""
    pcall(function()
        verb = string.upper(entry.verbText or "")
    end)
    return verb == "EXAMINE" or entry.actionVerbType == MiniMenuActionVerbType.EXAMINE
end

function TOG.isWallActionAtTile(entry, tileX, tileZ)
    if not TOG.isWeepingWallEntry(entry) or entry.locData == nil then
        return false
    end
    local ok, x, z = pcall(function()
        return entry.locData.coordGridX, entry.locData.coordGridZ
    end)
    return ok and x == tileX and z == tileZ
end

function TOG.isGreenWallEntry(entry)
    local targetX, targetZ
    pcall(function()
        targetX = entry.locData.coordGridX
        targetZ = entry.locData.coordGridZ
    end)

    local hasGreenTear = false
    local hasBlueTear = false
    local playerCoord = nil
    pcall(function()
        playerCoord = Player.GetEntity().coordGrid
    end)
    if playerCoord ~= nil and targetX ~= nil and targetZ ~= nil then
        local ok, nearby = pcall(function()
            return LocList.ByDistance(playerCoord, 12, true)
        end)
        if ok and nearby ~= nil then
            for _, loc in ipairs(nearby) do
                local okLoc, x, z, configName, parentName, displayName = pcall(function()
                    local coord = loc.coordGrid
                    local config = loc.config
                    local parent = loc.parentConfig
                    return coord.x, coord.z,
                        string.upper((config and config.configName) or ""),
                        string.upper((parent and parent.configName) or ""),
                        string.upper(loc.displayName or "")
                end)
                if okLoc and x == targetX and z == targetZ then
                    local tearObjectName = configName .. " " .. parentName .. " " .. displayName
                    if tearObjectName:find("GREEN TEARS", 1, true) ~= nil
                        or tearObjectName:find("_BAD_VAR", 1, true) ~= nil then
                        hasGreenTear = true
                    end
                    if tearObjectName:find("BLUE TEARS", 1, true) ~= nil
                        or tearObjectName:find("_GOOD_VAR", 1, true) ~= nil then
                        hasBlueTear = true
                    end
                end
            end
        end
    end

    return hasGreenTear and not hasBlueTear
end

function TOG.onMiniMenuReady(event)
    if not TOG.badWallSafetyEnabled then
        return
    end

    local menu = event.miniMenu
    if menu == nil then
        return
    end

    local entries = menu.entries
    if entries == nil then
        return
    end
    local targetCollectEntry
    for _, entry in ipairs(entries) do
        if TOG.isCollectFromEntry(entry) then
            targetCollectEntry = entry
            break
        end
    end
    if targetCollectEntry == nil then
        return
    end

    if not TOG.isGreenWallEntry(targetCollectEntry) then
        return
    end

    local targetX, targetZ
    pcall(function()
        targetX = targetCollectEntry.locData.coordGridX
        targetZ = targetCollectEntry.locData.coordGridZ
    end)
    if targetX == nil or targetZ == nil then
        return
    end

    local collectIndex, examineIndex
    for index, entry in ipairs(entries) do
        if TOG.isWallActionAtTile(entry, targetX, targetZ) then
            if TOG.isCollectFromEntry(entry) then
                collectIndex = collectIndex or index
            elseif TOG.isExamineEntry(entry) then
                examineIndex = index
            end
        end
    end

    if examineIndex ~= nil and collectIndex ~= nil then
        if collectIndex ~= 1 then
            menu:Swap(collectIndex, 1)
        end
        entries = menu.entries
        local lastIndex = #entries
        local currentExamineIndex
        for index, entry in ipairs(entries) do
            if TOG.isWallActionAtTile(entry, targetX, targetZ) and TOG.isExamineEntry(entry) then
                currentExamineIndex = index
            end
        end
        if currentExamineIndex ~= nil and currentExamineIndex ~= lastIndex then
            menu:Swap(currentExamineIndex, lastIndex)
        end
    end
end

Event.MiniMenuReady.Subscribe("tog_helper_bad_wall_safe_menu", TOG.onMiniMenuReady)

function TOG.ensureTimerLabel()
    local timeLeftLabel = ui.Interfaces:GetComponent(TOG.TOG_INTERFACE_ID, TOG.TIME_LEFT_LABEL_ID)
    if timeLeftLabel == nil or timeLeftLabel.type ~= ui.ComponentType.LABEL then
        TOG.timerText = nil
        return nil
    end

    local visibleOK, interfaceVisible = pcall(function()
        return timeLeftLabel.visibleGlobal
    end)
    local isVisible = visibleOK and interfaceVisible == true

    timeLeftLabel:SetPos(20, 9)
    timeLeftLabel:SetSize(140, 14)
    timeLeftLabel.alignHorizontal = ui.AlignMode.CENTRE
    timeLeftLabel.alignVertical = ui.AlignMode.CENTRE
    TOG.timerText = timeLeftLabel

    TOG.collectionStatusLabel = ui.Interfaces:GetComponent(TOG.TOG_INTERFACE_ID, TOG.COLLECTION_STATUS_LABEL_ID)
    if TOG.collectionStatusLabel ~= nil and TOG.collectionStatusLabel.type == ui.ComponentType.LABEL then
        pcall(function()
            TOG.collectionStatusLabel.content = TOG.collectionState
        end)
    else
        TOG.collectionStatusLabel = nil
    end
    return isVisible
end

function TOG.setCollectionState(state)
    TOG.collectionState = state
    if TOG.collectionStatusLabel ~= nil then
        pcall(function()
            TOG.collectionStatusLabel.content = state
        end)
    end
end

function TOG.onMiniMenuEntrySelected(event)
    local entry = event.entry
    local configName = ""
    local displayName = ""
    if entry ~= nil and entry.locData ~= nil and entry.locData.config ~= nil then
        pcall(function()
            configName = entry.locData.config.configName or ""
            displayName = entry.locData.config.name or ""
        end)
    end

    local subject = entry and entry.subjectText or ""
    local target = string.upper(table.concat({ tostring(configName), tostring(displayName), tostring(subject) }, " "))
    if target:find("BLUE", 1, true) or target:find("WEEPING_WALL_GOOD", 1, true) then
        TOG.setCollectionState("Collecting Blue Tears")
    elseif target:find("GREEN", 1, true) or target:find("WEEPING_WALL_BAD", 1, true) then
        TOG.setCollectionState("Collecting Green Tears")
    else
        TOG.setCollectionState("Not Collecting")
    end

end


Event.MiniMenuEntrySelected.Subscribe("tog_helper_collection_target", TOG.onMiniMenuEntrySelected)
