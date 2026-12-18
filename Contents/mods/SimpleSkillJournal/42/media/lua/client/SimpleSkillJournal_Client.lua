-- SimpleSkillJournal - interface do cliente
-- Confere as regras na hora (aviso instantaneo). So comeca a barra de 60s
-- quando tudo esta certo; o servidor confere de novo no final.
local SSJ = require "SimpleSkillJournal_Shared"

local function warn(player, code)
    local msg = SSJ.message(code)
    if msg then player:Say(msg) end   -- codes sem mensagem ficam em silencio
end

local function queueAction(player, mode, item)
    if not player or not item then return end
    local code
    if mode == "save" then
        code = SSJ.checkSave(player, item)
    else
        code = SSJ.checkRecover(player, item)
    end
    if code then
        warn(player, code)
        return
    end
    ISInventoryPaneContextMenu.transferIfNeeded(player, item)
    ISTimedActionQueue.add(SSJ_JournalAction:new(player, item, mode))
end

local function onSaveOption(player, item)
    queueAction(player, "save", item)
end

local function onRecoverOption(player, item)
    queueAction(player, "recover", item)
end

-- Igual ao "Ler" do jogo base: no escuro (ou analfabeto) a opcao fica vermelha
-- com a dica do proprio jogo, e nao pode ser clicada.
local function blockLikeReading(option, player, item)
    option.iconTexture = item:getTex()
    local reason = nil
    if player:tooDarkToRead() then
        reason = getText("ContextMenu_TooDark")
    elseif CharacterTrait and CharacterTrait.ILLITERATE and player:hasTrait(CharacterTrait.ILLITERATE) then
        reason = getText("ContextMenu_Illiterate")
    end
    if reason then
        option.notAvailable = true
        local tip = ISInventoryPaneContextMenu.addToolTip()
        tip.description = reason
        option.toolTip = tip
    end
end

local function onFillInventoryObjectContextMenu(playerNum, context, items)
    if not context then return end
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    local actualItems = ISInventoryPane.getActualItems(items)
    if not actualItems then return end

    local journal = nil
    for i = 1, #actualItems do
        local item = actualItems[i]
        if item and instanceof(item, "InventoryItem") and SSJ.isJournal(item) then
            journal = item
            break
        end
    end
    if not journal then return end

    -- Gravar: so aparece com superficie de trabalho por perto (igual receitas vanilla).
    if SSJ.hasSurfaceNearby(player) then
        local saveOpt = context:addOption(getText("IGUI_SSJ_OptSave"), player, onSaveOption, journal)
        blockLikeReading(saveOpt, player, journal)
    end
    local recOpt = context:addOption(getText("IGUI_SSJ_OptRecover"), player, onRecoverOption, journal)
    blockLikeReading(recOpt, player, journal)
end

-- Resultado que chega do servidor (ou do proprio jogo, no solo) ao fim da barra.
local function onServerCommand(module, command, args)
    if module ~= SSJ.MODULE then return end
    -- solo com tela dividida: a mensagem vai para o jogador que usou o diario
    local playerNum = args and tonumber(args.playerNum)
    local player = (playerNum and getSpecificPlayer(playerNum)) or getPlayer()
    if not player then return end

    if command == "saved" then
        local uses = tonumber(args and args.usesLeft) or SSJ.MAX_USES
        player:Say(getText("IGUI_SSJ_Saved", tostring(uses)))
    elseif command == "recover_ok" then
        if args and args.destroyed then
            player:Say(getText("IGUI_SSJ_RecoveredDestroyed"))
        else
            local uses = tonumber(args and args.usesLeft) or 0
            player:Say(getText("IGUI_SSJ_Recovered", tostring(uses)))
        end
    elseif command == "error" then
        warn(player, args and args.code)
    end
    player:getInventory():setDrawDirty(true)
end

-- Cada personagem ganha um ID proprio (personagem novo depois de morrer = ID novo).
-- O cliente cuida do modData do jogador e envia ao servidor.
local function onCreatePlayer(playerNum, player)
    if not player then return end
    local _, created = SSJ.ensureCharID(player)
    if created and isClient() and player.transmitModData then
        player:transmitModData()
    end
end

Events.OnCreatePlayer.Add(onCreatePlayer)
Events.OnFillInventoryObjectContextMenu.Add(onFillInventoryObjectContextMenu)
Events.OnServerCommand.Add(onServerCommand)
