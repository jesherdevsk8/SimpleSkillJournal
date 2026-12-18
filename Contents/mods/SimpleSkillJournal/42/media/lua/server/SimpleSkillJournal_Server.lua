-- SimpleSkillJournal - logica autoritativa (servidor no MP, local no solo)
-- Roda ao fim da barra de progresso (SSJ_JournalAction:complete). Confere as
-- mesmas regras do cliente de novo, para ninguem burlar pelo cliente.
if isClient() then return end

local SSJ = require "SimpleSkillJournal_Shared"

local function sendResult(player, command, args)
    args = args or {}
    if isServer() then
        sendServerCommand(player, SSJ.MODULE, command, args)
    else
        -- solo: sendServerCommand nao entrega nada; manda direto para a interface,
        -- dizendo qual jogador local (tela dividida) deve receber a mensagem
        args.playerNum = SSJ.playerSlot(player)
        triggerEvent("OnServerCommand", SSJ.MODULE, command, args)
    end
end

local function syncItem(player, item)
    if syncItemFields then syncItemFields(player, item) end
end

local function refreshItemName(item, md)
    local username = SSJ.ownerFields(md)
    local newName = SSJ.ownedName(username)
    if item:getName() ~= newName then
        item:setName(newName)
        item:setCustomName(true)
    end
end

local function removeJournal(player, item)
    local container = item:getContainer() or player:getInventory()
    container:Remove(item)
    if sendRemoveItemFromContainer then sendRemoveItemFromContainer(container, item) end
end

local function inInventory(player, item)
    return item and player:getInventory():containsID(item:getID())
end

local function captureSkills(player)
    local snapshot, levels, boosts, total = {}, {}, {}, 0
    for i = 0, Perks.getMaxIndex() - 1 do
        local perk = Perks.fromIndex(i)
        if perk and perk:getParent() ~= Perks.None then
            local xp = player:getXp():getXP(perk)
            if xp and xp > 0 then
                snapshot[perk:getId()] = xp
                levels[perk:getId()] = player:getPerkLevel(perk)
                local boost = SSJ.perkBoost(player, perk)
                if boost > 0 then boosts[perk:getId()] = boost end
                total = total + 1
            end
        end
    end
    return snapshot, levels, boosts, total
end

local function handleSave(player, item)
    if not inInventory(player, item) then return sendResult(player, "error", { code = "not_found" }) end
    local code = SSJ.checkSave(player, item)
    if code then return sendResult(player, "error", { code = code }) end

    local md = item:getModData()
    local usesLeft = SSJ.MAX_USES
    if SSJ.isBound(md) then
        usesLeft = SSJ.usesLeft(md) or SSJ.MAX_USES   -- regravar nao reinicia recuperacoes
    end

    local username, steamID = SSJ.accountIdentity(player)
    md[SSJ.KEY_OWNER_USER] = username
    md[SSJ.KEY_OWNER_STEAM] = steamID
    md[SSJ.KEY_OWNER_SLOT] = SSJ.isSinglePlayer() and SSJ.playerSlot(player) or nil
    md[SSJ.KEY_USES_LEFT] = usesLeft
    md[SSJ.KEY_SAVED_CHAR] = SSJ.ensureCharID(player)

    local snapshot, levels, boosts, savedCount = captureSkills(player)
    md[SSJ.KEY_SAVED_XP] = snapshot
    md[SSJ.KEY_SAVED_LEVELS] = levels
    md[SSJ.KEY_SAVED_BOOST] = boosts
    local gt = getGameTime()
    md[SSJ.KEY_SAVED_DATE] = string.format("%02d/%02d/%04d", gt:getDay() + 1, gt:getMonth() + 1, gt:getYear())
    md[SSJ.KEY_SAVED_DAYS] = math.floor((player:getHoursSurvived() or 0) / 24)

    refreshItemName(item, md)
    syncItem(player, item)
    if player.flagForHotSave then player:flagForHotSave() end

    sendResult(player, "saved", { usesLeft = usesLeft, skills = savedCount })
end

local function handleRecover(player, item)
    if not inInventory(player, item) then return sendResult(player, "error", { code = "not_found" }) end
    local code = SSJ.checkRecover(player, item)
    if code then return sendResult(player, "error", { code = code }) end

    local md = item:getModData()
    local gained, skillsRecovered = 0, 0
    for perkID, savedXP in pairs(md[SSJ.KEY_SAVED_XP]) do
        local perk = Perks.FromString(perkID)
        savedXP = tonumber(savedXP)
        if perk and savedXP and savedXP > 0 and perk:getParent() ~= Perks.None then
            local currentXP = player:getXp():getXP(perk) or 0
            local target = SSJ.recoverTarget(player, perk, perkID, savedXP, md)
            if target > currentXP then
                addXpNoMultiplier(player, perk, target - currentXP)
                local afterXP = player:getXp():getXP(perk) or currentXP
                if afterXP > currentXP then
                    gained = gained + (afterXP - currentXP)
                    skillsRecovered = skillsRecovered + 1
                end
            end
        end
    end

    if gained <= 0 then return sendResult(player, "error", { code = "no_diff" }) end

    local usesLeft = (SSJ.usesLeft(md) or 1) - 1
    md[SSJ.KEY_USES_LEFT] = usesLeft
    md[SSJ.KEY_RECOVER_CHAR] = SSJ.ensureCharID(player)
    refreshItemName(item, md)

    local destroyed = false
    if usesLeft <= 0 then
        removeJournal(player, item)
        destroyed = true
    else
        syncItem(player, item)
    end
    if player.flagForHotSave then player:flagForHotSave() end

    sendResult(player, "recover_ok", {
        usesLeft = math.max(usesLeft, 0),
        destroyed = destroyed,
        gained = gained,
        skills = skillsRecovered,
    })
end

-- Chamado pelo complete() da SSJ_JournalAction, so depois da barra de progresso.
-- Nao ha comando de cliente: assim ninguem pula o tempo de espera.
SSJ_Server = {}
function SSJ_Server.handle(player, mode, item)
    if not player then return end
    local handler
    if mode == "save" then
        handler = handleSave
    elseif mode == "recover" then
        handler = handleRecover
    else
        return
    end
    -- um erro aqui nao pode derrubar a acao nem deixar o jogador sem resposta
    local ok, err = pcall(handler, player, item)
    if not ok then
        print("[SimpleSkillJournal] " .. tostring(mode) .. " failed: " .. tostring(err))
        sendResult(player, "error", { code = "failed" })
    end
end
