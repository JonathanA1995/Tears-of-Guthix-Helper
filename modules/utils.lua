TOG.SKILLS = {
    SkillType.ATTACK, SkillType.DEFENCE, SkillType.STRENGTH, SkillType.HITPOINTS,
    SkillType.RANGED, SkillType.PRAYER, SkillType.MAGIC, SkillType.COOKING,
    SkillType.WOODCUTTING, SkillType.FLETCHING, SkillType.FISHING, SkillType.FIREMAKING,
    SkillType.CRAFTING, SkillType.SMITHING, SkillType.MINING, SkillType.HERBLORE,
    SkillType.AGILITY, SkillType.THIEVING, SkillType.SLAYER, SkillType.FARMING,
    SkillType.RUNECRAFTING, SkillType.HUNTER, SkillType.CONSTRUCTION, SkillType.SUMMONING,
    SkillType.DUNGEONEERING, SkillType.DIVINATION, SkillType.INVENTION,
    SkillType.ARCHAEOLOGY, SkillType.NECROMANCY,
}

TOG.SKILL_TO_STAT_ICON_KEY = {
    [SkillType.ATTACK] = 1,
    [SkillType.STRENGTH] = 2,
    [SkillType.RANGED] = 3,
    [SkillType.MAGIC] = 4,
    [SkillType.DEFENCE] = 5,
    [SkillType.HITPOINTS] = 6,
    [SkillType.PRAYER] = 7,
    [SkillType.AGILITY] = 8,
    [SkillType.HERBLORE] = 9,
    [SkillType.THIEVING] = 10,
    [SkillType.CRAFTING] = 11,
    [SkillType.RUNECRAFTING] = 12,
    [SkillType.MINING] = 13,
    [SkillType.SMITHING] = 14,
    [SkillType.FISHING] = 15,
    [SkillType.COOKING] = 16,
    [SkillType.FIREMAKING] = 17,
    [SkillType.WOODCUTTING] = 18,
    [SkillType.FLETCHING] = 19,
    [SkillType.SLAYER] = 20,
    [SkillType.FARMING] = 21,
    [SkillType.CONSTRUCTION] = 22,
    [SkillType.HUNTER] = 23,
    [SkillType.SUMMONING] = 24,
    [SkillType.DUNGEONEERING] = 25,
    [SkillType.DIVINATION] = 26,
    [SkillType.INVENTION] = 27,
    [SkillType.ARCHAEOLOGY] = 28,
    [SkillType.NECROMANCY] = 29,
}

local ORNATE_BOWL_ACHIEVEMENT_ID = 2196
local POH_UNLOCK_QUEST_CONFIG_ID = 532
local ARCHAEOLOGY_TUTORIAL_ACHIEVEMENT_ID = 2268
local NECROMANCY_TUTORIAL_QUEST_ID = 493
local QUEST_CAPE_RACK_VARPLAYER = "poh_costume_room_1"
local QUEST_CAPE_RACK_BIT = 25

local TOG_LEVEL_120_SKILLS = {
    [SkillType.SLAYER] = true,
    [SkillType.DUNGEONEERING] = true,
    [SkillType.HERBLORE] = true,
    [SkillType.ARCHAEOLOGY] = true,
    [SkillType.FARMING] = true,
    [SkillType.NECROMANCY] = true,
}

local TOG_LEVEL_110_SKILLS = {
    [SkillType.MINING] = true,
    [SkillType.SMITHING] = true,
    [SkillType.WOODCUTTING] = true,
    [SkillType.FLETCHING] = true,
    [SkillType.FIREMAKING] = true,
    [SkillType.CRAFTING] = true,
    [SkillType.RUNECRAFTING] = true,
}

function TOG.readNamedVariable(variableName)
    for _, domain in ipairs({ var.VarPlayer, var.VarClient, var.VarBit }) do
        local ok, variable = pcall(function()
            return domain[variableName]
        end)
        if ok and variable ~= nil then
            local valueOK, value = pcall(function()
                return variable.value
            end)
            if valueOK and value ~= nil then
                return value
            end
        end
    end
    return nil
end

function TOG.formatTime(seconds)
    seconds = math.max(0, math.ceil(seconds))
    return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

function TOG.formatTimeLeft()
    if TOG.timeDisplayMode == TOG.TIME_DISPLAY_TICKS then
        return string.format("%d / %d ticks", TOG.remainingTicks or 0, TOG.totalTicks or 0)
    end
    return TOG.formatTime((TOG.remainingTicks or 0) * TOG.TICK_SECONDS)
end

function TOG.formatXP(value)
    local integer = math.floor(math.abs(value))
    local grouped = tostring(integer):reverse():gsub("(%d%d%d)", "%1,")
    local formatted = grouped:reverse()
    if value < 0 then
        return "-" .. formatted
    end
    return formatted
end

function TOG.getQuestPointTotal()
    local questPoints = tonumber(TOG.readNamedVariable("QP"))
    if questPoints ~= nil and questPoints >= 0 and questPoints <= 500 then
        return math.floor(questPoints), "QP"
    end
    return 0, "QP unavailable"
end

function TOG.hasQuestCapePerkItem()
    local rackValue = tonumber(TOG.readNamedVariable(QUEST_CAPE_RACK_VARPLAYER))
    if rackValue ~= nil then
        local unsignedRackValue = rackValue % 4294967296
        local questCapeStored = math.floor(unsignedRackValue / 2 ^ QUEST_CAPE_RACK_BIT) % 2 == 1
        if questCapeStored then
            return true, "cape rack"
        end
    end

    local ok, worn = pcall(function()
        return Inventory.Find(config.Inv.WORN)
    end)
    if not ok or worn == nil then
        return false
    end

    local slotsOK, slots = pcall(function()
        if not worn.isValid then
            return nil
        end
        return worn:GetSlots()
    end)
    if not slotsOK or type(slots) ~= "table" then
        return false
    end

    for _, slot in ipairs(slots) do
        local itemOK, itemName = pcall(function()
            return slot.obj.configName
        end)
        if itemOK and itemName ~= nil then
            itemName = string.upper(itemName)
            if itemName == "SKILLCAPE_QP" or itemName == "SKILLCAPE_QP_RETRO" then
                return true, itemName
            end
        end
    end
    return false
end

function TOG.hasOrnateBowl()
    local ok, progress = pcall(function()
        return config.Achievement.FromID(ORNATE_BOWL_ACHIEVEMENT_ID).progress
    end)
    return ok and progress == -2
end

local function hasAchievement(id)
    local ok, completed = pcall(function()
        return config.Achievement.FromID(id).progress == -2
    end)
    return ok and completed
end

function TOG.hasCompletedQuest(id)
    local ok, completed = pcall(function()
        return config.Quest.FromID(id).hasFinishedQuest
    end)
    return ok and completed == true
end

local function hasConstructionAccess()
    return TOG.hasCompletedQuest(POH_UNLOCK_QUEST_CONFIG_ID)
end

local function canTrainSkill(skill)
    if skill == SkillType.INVENTION then
        local ok, smithing, divination, crafting = pcall(function()
            return Player.GetLevelUncapped(SkillType.SMITHING),
                Player.GetLevelUncapped(SkillType.DIVINATION),
                Player.GetLevelUncapped(SkillType.CRAFTING)
        end)
        local tutorialState = tonumber(TOG.readNamedVariable("invent_tutorial_state"))
        return ok and type(smithing) == "number" and type(divination) == "number"
            and type(crafting) == "number" and smithing >= 80 and divination >= 80 and crafting >= 80
            and tutorialState ~= nil and tutorialState >= 105
    elseif skill == SkillType.ARCHAEOLOGY then
        return hasAchievement(ARCHAEOLOGY_TUTORIAL_ACHIEVEMENT_ID)
    elseif skill == SkillType.NECROMANCY then
        return TOG.hasCompletedQuest(NECROMANCY_TUTORIAL_QUEST_ID)
    end
    return true
end

local function getTearsExperienceLevel(xp)
    local accumulatedExperience = 0
    local level = 1
    for thresholdLevel = 1, 49 do
        accumulatedExperience = accumulatedExperience
            + math.floor(thresholdLevel + 300 * 2 ^ (thresholdLevel / 7))
        if xp < math.floor(accumulatedExperience / 4) then
            break
        end
        level = thresholdLevel + 1
    end
    return level
end

function TOG.getXPPerTear()
    local skills = {}
    local experienceBySkill = {}
    local allSkillsAtLeast99 = true
    local equalExperience = true
    local firstXP = nil
    local inventionXP = nil
    for _, skill in ipairs(TOG.SKILLS) do
        local ok, level, xp = pcall(function()
            return Player.GetLevelUncapped(skill), Player.GetXPUncapped(skill)
        end)
        if ok and type(xp) == "number" then
            experienceBySkill[skill] = xp
            if skill == SkillType.INVENTION then
                inventionXP = xp
            end
        end
        local skillEligible = canTrainSkill(skill)
        local requirementEligible = skill ~= SkillType.CONSTRUCTION or hasConstructionAccess()
        if ok and skillEligible and requirementEligible and type(level) == "number" and type(xp) == "number" then
            skills[#skills + 1] = { skill = skill, level = level, xp = xp }
            allSkillsAtLeast99 = allSkillsAtLeast99 and level >= 99
            if firstXP == nil then
                firstXP = xp
            else
                equalExperience = equalExperience and xp == firstXP
            end
        end
    end

    if #skills == 0 then
        return nil
    end

    local function candidatesFrom(pool)
        local candidates, minLevel, minXP = {}, nil, nil
        for _, entry in ipairs(pool) do
            if minLevel == nil or entry.level < minLevel or (entry.level == minLevel and entry.xp < minXP) then
                candidates = { entry }
                minLevel = entry.level
                minXP = entry.xp
            elseif entry.level == minLevel and entry.xp == minXP then
                candidates[#candidates + 1] = entry
            end
        end
        return candidates
    end

    local chosen
    local six120SkillsAboveInvention = inventionXP ~= nil
    for skill in pairs(TOG_LEVEL_120_SKILLS) do
        if experienceBySkill[skill] == nil or experienceBySkill[skill] <= inventionXP then
            six120SkillsAboveInvention = false
            break
        end
    end
    if equalExperience then
        for _, entry in ipairs(skills) do
            if entry.skill == SkillType.CONSTRUCTION then
                chosen = { entry }
                break
            end
        end
    end

    if chosen == nil and allSkillsAtLeast99 then
        local higherCap120, higherCap110 = {}, {}
        for _, entry in ipairs(skills) do
            if TOG_LEVEL_120_SKILLS[entry.skill] and entry.level < 120 then
                higherCap120[#higherCap120 + 1] = entry
            elseif TOG_LEVEL_110_SKILLS[entry.skill] and entry.level < 110 then
                higherCap110[#higherCap110 + 1] = entry
            end
        end
        if inventionXP ~= nil and six120SkillsAboveInvention then
            for _, entry in ipairs(skills) do
                if entry.skill == SkillType.INVENTION then
                    higherCap120[#higherCap120 + 1] = entry
                    break
                end
            end
        end
        if #higherCap120 > 0 then
            chosen = candidatesFrom(higherCap120)
        elseif #higherCap110 > 0 then
            chosen = candidatesFrom(higherCap110)
        end
    end

    chosen = chosen or candidatesFrom(skills)
    local candidateSkills, lowestLevel = {}, nil
    for _, entry in ipairs(chosen) do
        candidateSkills[#candidateSkills + 1] = entry.skill
        if lowestLevel == nil or entry.level < lowestLevel then
            lowestLevel = entry.level
        end
    end

    local target = chosen[1]
    if target == nil then
        return nil
    end

    local ornateBowl = TOG.hasOrnateBowl()
    local levelCap = ornateBowl and 50 or 30
    local experienceLevel = target.skill == SkillType.INVENTION and getTearsExperienceLevel(target.xp / 2) or target.level
    return math.min(experienceLevel, levelCap) * 6, lowestLevel, target.skill, levelCap, ornateBowl, candidateSkills
end

function TOG.getRunTearCount(rawTearCount)
    if rawTearCount == nil then
        return nil
    end
    if TOG.runStartTearCount == nil then
        TOG.runStartTearCount = rawTearCount
    end
    return math.max(0, rawTearCount - TOG.runStartTearCount)
end

function TOG.getSkillSprite(skill)
    local statIconKey = TOG.SKILL_TO_STAT_ICON_KEY[skill]
    if statIconKey == nil then
        return nil
    end

    local ok, sprite = pcall(function()
        if TOG.statToIconEnum == nil then
            TOG.statToIconEnum = config.Enum.FromID(TOG.STAT_TO_ICON_ENUM_ID)
        end
        return TOG.statToIconEnum:GetOutputValue(statIconKey)
    end)
    return ok and sprite or nil
end

function TOG.getTimeLeftColour()
    local fraction = (TOG.remainingTicks or 0) / math.max(1, TOG.totalTicks or 1)
    if fraction <= 0.2 then
        return Vector4.new(1.0, 0.24, 0.18, 1.0)
    elseif fraction <= 0.5 then
        return Vector4.new(1.0, 0.82, 0.18, 1.0)
    end
    return Vector4.new(0.35, 0.95, 0.45, 1.0)
end

function TOG.isPlayerInsideTogArena()
    local ok, coordGrid = pcall(function()
        return Player.GetEntity().coordGrid
    end)
    if not ok or coordGrid == nil then
        return false
    end

    local tileOK, level, x, z = pcall(function()
        return coordGrid.level, coordGrid.x, coordGrid.z
    end)
    return tileOK
        and type(level) == "number"
        and type(x) == "number"
        and type(z) == "number"
        and level == TOG.TOG_ARENA_CENTER_LEVEL
        and math.abs(x - TOG.TOG_ARENA_CENTER_X) <= TOG.TOG_ARENA_RADIUS
        and math.abs(z - TOG.TOG_ARENA_CENTER_Z) <= TOG.TOG_ARENA_RADIUS
end
