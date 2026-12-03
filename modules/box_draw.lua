function TOG.streamBoxShape(width, height, length, filled)
    local shape = ShapeData.new()
    local halfWidth, halfLength = width / 2, length / 2
    shape.positions = {
        Vector3.new(-halfWidth, 0, -halfLength), Vector3.new(halfWidth, 0, -halfLength),
        Vector3.new(halfWidth, 0, halfLength), Vector3.new(-halfWidth, 0, halfLength),
        Vector3.new(-halfWidth, height, -halfLength), Vector3.new(halfWidth, height, -halfLength),
        Vector3.new(halfWidth, height, halfLength), Vector3.new(-halfWidth, height, halfLength),
    }
    if filled then
        shape.tris = {
            0, 2, 1, 0, 3, 2,
            4, 5, 6, 4, 6, 7,
            3, 2, 6, 3, 6, 7,
            0, 5, 1, 0, 4, 5,
            0, 3, 7, 0, 7, 4,
            1, 2, 6, 1, 6, 5,
        }
    else
        shape.lines = {
            0, 1, 1, 2, 2, 3, 3, 0,
            4, 5, 5, 6, 6, 7, 7, 4,
            0, 4, 1, 5, 2, 6, 3, 7,
        }
    end
    return shape
end

function TOG.startStreamTimer(key, color)
    local entry = TOG.streamTimerOverlays[key]
    if entry == nil then
        entry = { active = false, color = color }
        TOG.streamTimerOverlays[key] = entry
    end
    entry.active = true
    entry.color = color
    entry.spawnClock = TOG.visualTimeSeconds
    entry.missedTicks = 0
    return entry
end

function TOG.updateStreamTimerStates(targets)
    local used = {}
    local drawTargets = {}
    for _, target in ipairs(targets) do
        local key = target.timerKey:gsub("[^%w_]", "_")
        local entry = TOG.streamTimerOverlays[key]
        if entry == nil then
            entry = { active = false, color = target.color }
            TOG.streamTimerOverlays[key] = entry
        end
        if not entry.active then
            entry = TOG.startStreamTimer(key, target.color)
        end
        entry.color = target.color
        entry.missedTicks = 0
        entry.positioned = true
        used[key] = true
        drawTargets[#drawTargets + 1] = target
    end

    for key, entry in pairs(TOG.streamTimerOverlays) do
        if not used[key] then
            entry.missedTicks = (entry.missedTicks or 0) + 1
            if entry.active and entry.missedTicks <= 1 then
                entry.positioned = false
            else
                entry.active = false
                entry.positioned = false
            end
            local label = TOG.streamTimerLabels[key]
            if label ~= nil then
                pcall(function() label.hidden = true end)
            end
        end
    end
    TOG.activeStreamTimerTargets = drawTargets
end

function TOG.hideStreamTimerOverlays()
    TOG.activeStreamTimerTargets = {}
    for _, entry in pairs(TOG.streamTimerOverlays) do
        entry.active = false
        entry.spawnClock = nil
        entry.positioned = false
    end
    for _, label in pairs(TOG.streamTimerLabels) do
        pcall(function() label.hidden = true end)
    end
end

function TOG.drawStreamTimerLabels(drawEvent)
    TOG.visualTimeSeconds = TOG.visualTimeSeconds + math.max(0, drawEvent.timeDeltaSecs or 0)
    if not TOG.streamTimerTextEnabled or TOG.streamTimerParent == nil then
        for _, label in pairs(TOG.streamTimerLabels) do
            pcall(function() label.hidden = true end)
        end
        return
    end
    for _, target in ipairs(TOG.activeStreamTimerTargets) do
        local key = target.timerKey:gsub("[^%w_]", "_")
        local entry = TOG.streamTimerOverlays[key]
        if entry ~= nil and entry.active and entry.positioned then
            local label = TOG.streamTimerLabels[key]
            if label == nil then
                local ok, component = pcall(function()
                    local text = ui.Text.new(TOG.streamTimerParent)
                    text:SetSize(42, 18)
                    text.font = id.Font.MUSEO_SANS_15PT_REGULAR
                    text:AlignTo(ui.AlignMode.CENTRE)
                    text.isShadowed = true
                    return text
                end)
                if ok then
                    label = component
                    TOG.streamTimerLabels[key] = label
                end
            end
            if label ~= nil then
                local ok, screen = pcall(function()
                    return ScreenConvert.CoordFineToScreen(target.fine, target.height + 100)
                end)
                if ok and screen ~= nil then
                    local elapsed = math.max(0, TOG.visualTimeSeconds - (entry.spawnClock or TOG.visualTimeSeconds))
                    local remaining = TOG.STREAM_TIMER_DURATION_SECONDS - elapsed
                    pcall(function()
                        label.content = remaining > 0 and string.format("%.1fs", remaining) or "RNG"
                        label.colour = target.color == "collectable"
                            and Vector4.new(0.16, 0.55, 1.0, 1.0)
                            or Vector4.new(1.0, 0.22, 0.16, 1.0)
                        label:SetPos(math.floor(screen.x + 8), math.floor(screen.y - 9))
                        label.hidden = false
                    end)
                else
                    pcall(function() label.hidden = true end)
                end
            end
        end
    end
end

function TOG.clearStreamShapes()
    for key, entry in pairs(TOG.activeStreamShapes) do
        pcall(function()
            entry.fill:Destroy()
            entry.outline:Destroy()
        end)
        TOG.activeStreamShapes[key] = nil
    end
end

function TOG.updateStreamShapes(targets)
    local used = {}
    for _, target in ipairs(targets) do
        local key = target.key:gsub("[^%w_]", "_")
        local entry = TOG.activeStreamShapes[key]
        local width = math.max(1, target.width)
        local length = math.max(1, target.length)
        local height = math.max(1, target.height)
        local signature = string.format("%d:%d:%d", width, height, length)
        if entry == nil then
            local fill = ShapeList.CreateInstance("tog_stream_box_fill_" .. key)
            local outline = ShapeList.CreateInstance("tog_stream_box_outline_" .. key)
            if fill ~= nil and outline ~= nil then
                entry = { fill = fill, outline = outline }
                TOG.activeStreamShapes[key] = entry
            else
                if fill ~= nil then pcall(function() fill:Destroy() end) end
                if outline ~= nil then pcall(function() outline:Destroy() end) end
            end
        end
        if entry ~= nil then
            used[key] = true
            if entry.signature ~= signature then
                local ok, fillResult, outlineResult = pcall(function()
                    return entry.fill:SetShapeData(TOG.streamBoxShape(width, height, length, true)),
                        entry.outline:SetShapeData(TOG.streamBoxShape(width, height, length, false))
                end)
                if ok and fillResult and outlineResult then entry.signature = signature end
            end
            pcall(function()
                entry.fill.translation = target.fine.position
                entry.outline.translation = target.fine.position
                entry.fill.colour = target.color == "collectable" and 0x2080FF40 or 0xFF302A40
                entry.outline.colour = target.color == "collectable" and 0x2080FFE0 or 0xFF302AE0
                entry.outline.lineWidth = 3
                entry.fill.ignoreDepth = false
                entry.outline.ignoreDepth = false
            end)
        end
    end
    for key, entry in pairs(TOG.activeStreamShapes) do
        if not used[key] then
            pcall(function()
                entry.fill:Destroy()
                entry.outline:Destroy()
            end)
            TOG.activeStreamShapes[key] = nil
        end
    end
end

function TOG.classifyStreamColor(name)
    name = string.upper(tostring(name or ""))
    local isGreen = name:find("GREEN TEARS", 1, true) ~= nil
        or name:find("_BAD_VAR", 1, true) ~= nil
    local isBlue = name:find("BLUE TEARS", 1, true) ~= nil
        or name:find("_GOOD_VAR", 1, true) ~= nil
    return isBlue and not isGreen and "collectable"
        or isGreen and not isBlue and "red"
        or nil
end

function TOG.streamTileKey(coord)
    return string.format("%s:%s:%s", tostring(coord.level), tostring(coord.x), tostring(coord.z))
end

function TOG.refreshStreamBoxTargets(isInArena)
    if TOG.streamHighlightMode == TOG.STREAM_HIGHLIGHT_OFF or not isInArena then
        TOG.clearStreamShapes()
        TOG.hideStreamTimerOverlays()
        return
    end

    local playerOK, playerCoord = pcall(function()
        return Player.GetEntity().coordGrid
    end)
    if not playerOK or playerCoord == nil then
        TOG.clearStreamShapes()
        TOG.hideStreamTimerOverlays()
        return
    end

    local listOK, locations = pcall(function()
        return LocList.ByDistance(playerCoord, 12, true)
    end)
    if not listOK or locations == nil then
        TOG.clearStreamShapes()
        TOG.hideStreamTimerOverlays()
        return
    end

    local targets = {}
    local targetsByTile = {}
    for _, loc in ipairs(locations) do
        local locOK, data = pcall(function()
            local coord = loc.coordGrid
            local fine, boxWidth, boxHeight, boxLength
            local bounds = loc.aabb
            if bounds ~= nil
                and bounds.minX <= bounds.maxX
                and bounds.minY <= bounds.maxY
                and bounds.minZ <= bounds.maxZ then
                boxWidth = bounds.maxX - bounds.minX
                boxHeight = bounds.maxY - bounds.minY
                boxLength = bounds.maxZ - bounds.minZ
                fine = CoordFine.new(coord.level,
                    (bounds.minX + bounds.maxX) / 2, bounds.minY,
                    (bounds.minZ + bounds.maxZ) / 2)
            else
                local width = math.max(1, loc.width or 1)
                local length = math.max(1, loc.length or 1)
                fine = coord:ToCoordFine(true)
                fine.position = fine.position + Vector3.new((width - 1) * 256, 0, (length - 1) * 256)
                boxWidth, boxHeight, boxLength = width * 512, math.max(512, loc.height or 512), length * 512
            end
            local config = loc.config
            local parent = loc.parentConfig
            local name = string.upper((config and config.configName) or "")
                .. " " .. string.upper((parent and parent.configName) or "")
                .. " " .. string.upper(loc.displayName or "")
            return {
                coord = coord,
                fine = fine,
                color = TOG.classifyStreamColor(name),
                isValid = loc.isValid,
                isHidden = loc.isHidden,
                width = boxWidth,
                length = boxLength,
                height = boxHeight,
            }
        end)
        if locOK and data.color ~= nil and data.isValid ~= false and data.isHidden ~= true then
            local tileKey = TOG.streamTileKey(data.coord)
            local existing = targetsByTile[tileKey]
            if existing == nil then
                local target = {
                    key = tileKey,
                    timerKey = tileKey .. ":" .. data.color,
                    coord = data.coord,
                    fine = data.fine,
                    width = data.width,
                    length = data.length,
                    height = data.height,
                    color = data.color,
                }
                targets[#targets + 1] = target
                targetsByTile[tileKey] = target
            elseif existing.color ~= data.color then
                existing.color = "red"
                existing.timerKey = tileKey .. ":red"
            end
        end
    end
    if TOG.streamHighlightMode == TOG.STREAM_HIGHLIGHT_COLLECTABLE then
        local collectableTargets = {}
        for _, target in ipairs(targets) do
            if target.color == "collectable" then
                collectableTargets[#collectableTargets + 1] = target
            end
        end
        TOG.updateStreamShapes(collectableTargets)
        TOG.updateStreamTimerStates(collectableTargets)
    else
        TOG.updateStreamShapes(targets)
        TOG.updateStreamTimerStates(targets)
    end
end

function TOG.onStreamLocationAdded(event)
    pcall(function()
        if TOG.streamHighlightMode == TOG.STREAM_HIGHLIGHT_OFF or not TOG.isPlayerInsideTogArena() then
            return
        end
        local config = event.config
        local configName = config and config.configName or ""
        local displayName = config and config.name or ""
        local color = TOG.classifyStreamColor(configName .. " " .. displayName)
        if color == nil or (TOG.streamHighlightMode == TOG.STREAM_HIGHLIGHT_COLLECTABLE and color ~= "collectable") then
            return
        end
        local key = (TOG.streamTileKey(event.coordGrid) .. ":" .. color):gsub("[^%w_]", "_")
        TOG.startStreamTimer(key, color)
    end)
end


Event.LocAdded.Subscribe("tog_helper_stream_location_added", TOG.onStreamLocationAdded)
Event.Draw.Subscribe("tog_helper_stream_timer_overlay", TOG.drawStreamTimerLabels)
