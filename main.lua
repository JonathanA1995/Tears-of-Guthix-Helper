require("modules/settings")

TOG.remainingTicks = nil
TOG.totalTicks = nil
TOG.activeXPPerTear = nil
TOG.activeXPSkills = nil
TOG.currentXPSkills = nil
TOG.lastTimerActive = false
TOG.timerText = nil
TOG.collectionStatusLabel = nil
TOG.collectionState = "Not Collecting"
TOG.lastTearCount = nil
TOG.runStartTearCount = nil
TOG.tearTicksWithoutChange = 0
TOG.overlayPanel = nil
TOG.activeStreamShapes = {}
TOG.streamTimerParent = nil
TOG.streamTimerOverlays = {}
TOG.streamTimerLabels = {}
TOG.activeStreamTimerTargets = {}
TOG.visualTimeSeconds = 0
TOG.overlayTimeLabel = nil
TOG.overlayTimeText = nil
TOG.overlayTimerIcon = nil
TOG.overlayTearsLabel = nil
TOG.overlayTearsValue = nil
TOG.overlayTearsIcon = nil
TOG.overlayXPLabel = nil
TOG.overlayXPValue = nil
TOG.overlaySkillIcons = {}
TOG.statToIconEnum = nil

require("modules/utils")
require("modules/ui")
require("modules/box_draw")
require("modules/native_widget_edit")

function TOG.updateMinigameTimer()
    TOG.ensureTimerLabel()
    local xpData = { TOG.getXPPerTear() }
    TOG.currentXPSkills = xpData[6]
    local insideArena = TOG.isPlayerInsideTogArena()
    local isTimerActive = insideArena
    local timerJustStarted = isTimerActive and not TOG.lastTimerActive
    TOG.refreshStreamBoxTargets(isTimerActive)
    if timerJustStarted then
        local questPoints = TOG.getQuestPointTotal()
        local capePerk = TOG.hasQuestCapePerkItem()
        local totalSeconds = questPoints * TOG.TICK_SECONDS
        if capePerk then
            totalSeconds = totalSeconds + TOG.CAPE_BONUS_SECONDS
        end
        TOG.remainingTicks = math.ceil(totalSeconds / TOG.TICK_SECONDS)
        TOG.totalTicks = TOG.remainingTicks
        TOG.activeXPPerTear = xpData[1]
        TOG.activeXPSkills = xpData[6]
        TOG.lastTearCount = tonumber(TOG.readNamedVariable("TOG_TEARS_COLLECTED"))
        TOG.runStartTearCount = TOG.lastTearCount
        TOG.tearTicksWithoutChange = 0
        TOG.setCollectionState("Not Collecting")
    elseif not isTimerActive then
        TOG.remainingTicks = nil
        TOG.totalTicks = nil
        TOG.activeXPPerTear = nil
        TOG.activeXPSkills = nil
        TOG.setCollectionState("Not Collecting")
        TOG.lastTearCount = nil
        TOG.runStartTearCount = nil
        TOG.tearTicksWithoutChange = 0
    end

    if isTimerActive then
        local currentTearCount = tonumber(TOG.readNamedVariable("TOG_TEARS_COLLECTED"))
        if TOG.runStartTearCount == nil and currentTearCount ~= nil then
            TOG.runStartTearCount = currentTearCount
        end
        if currentTearCount ~= nil and TOG.lastTearCount ~= nil then
            local delta = currentTearCount - TOG.lastTearCount
            if delta > 0 then
                TOG.tearTicksWithoutChange = 0
                TOG.setCollectionState("Collecting Blue Tears")
            elseif delta < 0 then
                TOG.tearTicksWithoutChange = 0
                TOG.setCollectionState("Collecting Green Tears")
            else
                TOG.tearTicksWithoutChange = TOG.tearTicksWithoutChange + 1
                if TOG.tearTicksWithoutChange >= 3 and TOG.collectionState ~= "Not Collecting" then
                    TOG.setCollectionState("Not Collecting")
                end
            end
        elseif currentTearCount ~= nil then
            TOG.tearTicksWithoutChange = 0
        end
        TOG.lastTearCount = currentTearCount
    end

    if isTimerActive and TOG.remainingTicks ~= nil then
        if not timerJustStarted then
            TOG.remainingTicks = math.max(0, TOG.remainingTicks - 1)
        end
        if TOG.timerText ~= nil then
            pcall(function()
                TOG.timerText.content = "Time Left: " .. TOG.formatTimeLeft()
            end)
        end
    elseif TOG.timerText ~= nil then
        pcall(function()
            TOG.timerText.content = "Time Left"
            TOG.timerText.colour = Vector4.new(0.75, 0.46, 0.11, 1.0)
        end)
    end

    TOG.lastTimerActive = isTimerActive
    TOG.updateOverlay(isTimerActive)
    TOG.updateSkillTabMarkers()
end


Event.ServerLogic.Subscribe("tog_helper_server_logic", function()
    TOG.updateMinigameTimer()
end)
