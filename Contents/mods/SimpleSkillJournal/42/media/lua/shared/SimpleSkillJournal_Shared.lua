-- SimpleSkillJournal - regras compartilhadas (cliente avisa na hora, servidor confere de novo)
local SSJ = {}

SSJ.MODULE = "SimpleSkillJournal"
SSJ.ITEM_TYPE = "Base.SSJ_SkillJournal"
SSJ.MAX_USES = 2

-- modData do diario
SSJ.KEY_OWNER_USER = "SSJ_OwnerUsername"
SSJ.KEY_OWNER_STEAM = "SSJ_OwnerSteamID"
-- solo com tela dividida: qual jogador local (0-3) gravou. Todos dividem a mesma
-- conta Steam, entao sem isso o jogador 2 usaria o diario do jogador 1 (vivo).
SSJ.KEY_OWNER_SLOT = "SSJ_OwnerSlot"
SSJ.KEY_USES_LEFT = "SSJ_UsesLeft"
SSJ.KEY_SAVED_XP = "SSJ_SavedXP"
SSJ.KEY_SAVED_CHAR = "SSJ_SavedCharID"
SSJ.KEY_RECOVER_CHAR = "SSJ_LastRecoverCharID"
-- resumo (tooltip)
SSJ.KEY_SAVED_LEVELS = "SSJ_SavedLevels"
SSJ.KEY_SAVED_DATE = "SSJ_SavedDate"
SSJ.KEY_SAVED_DAYS = "SSJ_SavedDays"
-- bonus de profissao/tracos (niveis) do personagem que gravou
SSJ.KEY_SAVED_BOOST = "SSJ_SavedBoost"
-- modData do personagem: um ID novo para cada personagem (morreu = personagem novo = ID novo)
SSJ.KEY_PLAYER_CHAR = "SSJ_CharID"

-- codigos com mensagem (texto nos arquivos de traducao: IGUI_SSJ_Msg_<codigo>)
SSJ.MESSAGES = {
    not_found = true, not_owner = true, no_snapshot = true, same_char = true,
    no_diff = true, recover_first = true, no_progress = true, failed = true,
}

-- no_surface / no_light / depleted nao tem mensagem: a opcao de gravar nem aparece
-- sem superficie e luz, e o diario some depois da ultima recuperacao.
function SSJ.message(code)
    if not code or not SSJ.MESSAGES[code] then return nil end
    return getText("IGUI_SSJ_Msg_" .. code)
end

-- Texto traduzido, ou o padrao em ingles quando a traducao nao existe. No servidor
-- dedicado os textos IGUI_ do mod nao sao carregados e getText devolve a chave.
local function textOr(key, fallback, ...)
    local ok, text = pcall(getText, key, ...)
    if not ok or type(text) ~= "string" or text == "" or text:find(key, 1, true) then
        return fallback
    end
    return text
end

-- "Diario de Fulano" / "Fulano's Journal" (no idioma de quem roda o codigo;
-- no MP quem roda e o servidor, que fica no padrao em ingles)
function SSJ.ownedName(username)
    if type(username) ~= "string" or username == "" then
        username = textOr("IGUI_SSJ_Survivor", "Survivor")
    end
    return textOr("IGUI_SSJ_OwnedName", username .. "'s Journal", username)
end

function SSJ.isJournal(item)
    return item ~= nil and item.getFullType ~= nil and item:getFullType() == SSJ.ITEM_TYPE
end

function SSJ.isSinglePlayer()
    return not isServer() and not isClient()
end

-- ---------------------------------------------------------------- conta e dono
-- Nome mostrado no item: no MP e o usuario do servidor; no solo o jogo devolve
-- "NomeSobrenome" grudado, entao usa nome + sobrenome do personagem com espaco.
function SSJ.displayName(player)
    if SSJ.isSinglePlayer() then
        local ok, name = pcall(function()
            local d = player:getDescriptor()
            return d:getForename() .. " " .. d:getSurname()
        end)
        if ok and type(name) == "string" and name ~= " " then return name end
    end
    local username = player:getUsername()
    if type(username) ~= "string" then username = username and tostring(username) or "" end
    return username
end

function SSJ.accountIdentity(player)
    -- no solo o dono e conferido so pela conta Steam; o nome serve so para exibir
    local username = SSJ.displayName(player)

    local steamID = ""
    local ok, rawSteam = pcall(function() return player:getSteamID() end)
    if ok and rawSteam ~= nil then
        if type(rawSteam) == "string" then
            steamID = rawSteam
        else
            local num = tonumber(rawSteam)
            steamID = num and string.format("%.0f", num) or tostring(rawSteam)
        end
    end
    return username, steamID
end

function SSJ.ownerFields(md)
    local username = md[SSJ.KEY_OWNER_USER]
    local steamID = md[SSJ.KEY_OWNER_STEAM]
    if type(username) ~= "string" then username = username and tostring(username) or "" end
    if type(steamID) ~= "string" then steamID = steamID and tostring(steamID) or "" end
    return username, steamID
end

function SSJ.isBound(md)
    local username, steamID = SSJ.ownerFields(md)
    return username ~= "" or steamID ~= ""
end

function SSJ.playerSlot(player)
    local ok, num = pcall(function() return player:getPlayerNum() end)
    return (ok and tonumber(num)) or 0
end

function SSJ.isOwner(player, md)
    local ownerUser, ownerSteam = SSJ.ownerFields(md)
    local playerUser, playerSteam = SSJ.accountIdentity(player)
    -- solo: o "username" e o nome do personagem e muda quando voce morre;
    -- vale a conta Steam + o jogador local (tela dividida). Diarios gravados
    -- antes da 1.1.0 nao tem o slot e continuam valendo para qualquer um.
    if SSJ.isSinglePlayer() then
        if ownerSteam ~= playerSteam then return false end
        local slot = tonumber(md[SSJ.KEY_OWNER_SLOT])
        return slot == nil or slot == SSJ.playerSlot(player)
    end
    return ownerUser ~= "" and ownerSteam ~= "" and
        ownerUser == playerUser and ownerSteam == playerSteam
end

-- ---------------------------------------------------------------- personagem
function SSJ.getCharID(player)
    local id = player:getModData()[SSJ.KEY_PLAYER_CHAR]
    if type(id) == "string" and id ~= "" then return id end
    return nil
end

function SSJ.ensureCharID(player)
    local id = SSJ.getCharID(player)
    if id then return id, false end
    id = tostring(getTimestampMs()) .. "-" .. tostring(ZombRand(1000000))
    player:getModData()[SSJ.KEY_PLAYER_CHAR] = id
    return id, true
end

-- ---------------------------------------------------------------- superficie
-- Igual ao jogo base (receitas "AnySurfaceCraft"): qualquer superficie de trabalho
-- a ate 2 quadrados e alcancavel - mesa, balcao, pedra grande, mesinha de toco etc.
SSJ.SURFACE_RANGE = 2
function SSJ.hasSurfaceNearby(character)
    if not character then return false end
    local ok, result = pcall(function()
        local sq = character:getCurrentSquare()
        if not sq then return false end
        local cell = getCell()
        local x, y, z = sq:getX(), sq:getY(), sq:getZ()
        for dx = -SSJ.SURFACE_RANGE, SSJ.SURFACE_RANGE do
            for dy = -SSJ.SURFACE_RANGE, SSJ.SURFACE_RANGE do
                local s2 = cell:getGridSquare(x + dx, y + dy, z)
                if s2 and (s2 == sq or s2:canReachTo(sq)) then
                    local objs = s2:getObjects()
                    for i = 0, objs:size() - 1 do
                        if character:canUseAsGenericCraftingSurface(objs:get(i)) then
                            return true
                        end
                    end
                end
            end
        end
        return false
    end)
    return ok and result == true
end

-- Luz suficiente e saber ler (igual ao "Ler" do jogo base).
function SSJ.canRead(player)
    if not player or player:tooDarkToRead() then return false end
    if CharacterTrait and CharacterTrait.ILLITERATE and player:hasTrait(CharacterTrait.ILLITERATE) then
        return false
    end
    return true
end

function SSJ.canWriteHere(player)
    return SSJ.canRead(player) and SSJ.hasSurfaceNearby(player)
end

-- ---------------------------------------------------------------- XP
function SSJ.usesLeft(md)
    local n = tonumber(md[SSJ.KEY_USES_LEFT])
    if not n then return nil end
    return math.floor(n)
end

-- XP que vem de N niveis de bonus (profissao/tracos).
local function bonusXP(perk, levels)
    levels = tonumber(levels) or 0
    if levels <= 0 then return 0 end
    local ok, xp = pcall(function() return perk:getTotalXpForLevel(levels) end)
    return (ok and tonumber(xp)) or 0
end

function SSJ.perkBoost(player, perk)
    local ok, b = pcall(function() return player:getXp():getPerkBoost(perk) end)
    return (ok and tonumber(b)) or 0
end

-- XP alvo de uma habilidade ao recuperar: o XP gravado SEM o bonus da profissao/
-- tracos antigos, mais o bonus que o personagem novo ja tem. Nunca passa do gravado.
-- Ex.: era Chef (bonus em Culinaria) e voltou Carpinteiro: perde o bonus do Chef.
function SSJ.recoverTarget(player, perk, perkID, savedXP, md)
    local boosts = md and md[SSJ.KEY_SAVED_BOOST]
    local oldBoost = type(boosts) == "table" and tonumber(boosts[perkID]) or 0
    local target = savedXP - bonusXP(perk, oldBoost) + bonusXP(perk, SSJ.perkBoost(player, perk))
    if target > savedXP then target = savedXP end
    return target
end

-- Quanto XP falta para chegar ao alvo (nunca reduz habilidade).
function SSJ.missingXP(player, snapshot, md)
    local missing, skills = 0, 0
    if type(snapshot) ~= "table" then return 0, 0 end
    for perkID, savedXP in pairs(snapshot) do
        local perk = Perks.FromString(perkID)
        savedXP = tonumber(savedXP)
        if perk and savedXP and savedXP > 0 and perk:getParent() ~= Perks.None then
            local currentXP = player:getXp():getXP(perk) or 0
            local target = SSJ.recoverTarget(player, perk, perkID, savedXP, md)
            if target > currentXP then
                missing = missing + (target - currentXP)
                skills = skills + 1
            end
        end
    end
    return missing, skills
end

-- Regravar so vale se ganhou algum XP (qualquer quantidade) desde a ultima gravacao.
-- Diario em branco sempre pode gravar.
function SSJ.hasProgress(player, md)
    local snapshot = md[SSJ.KEY_SAVED_XP]
    if type(snapshot) ~= "table" then return true end
    for i = 0, Perks.getMaxIndex() - 1 do
        local perk = Perks.fromIndex(i)
        if perk and perk:getParent() ~= Perks.None then
            if (player:getXp():getXP(perk) or 0) > (tonumber(snapshot[perk:getId()]) or 0) then
                return true
            end
        end
    end
    return false
end

-- ---------------------------------------------------------------- regras
-- Retornam nil se pode, ou o codigo do erro (ver SSJ.MESSAGES).
function SSJ.checkSave(player, item)
    if not player or not SSJ.isJournal(item) then return "not_found" end
    if not SSJ.hasSurfaceNearby(player) then return "no_surface" end
    if not SSJ.canRead(player) then return "no_light" end
    local md = item:getModData()
    if SSJ.isBound(md) then
        if not SSJ.isOwner(player, md) then return "not_owner" end
        local uses = SSJ.usesLeft(md)
        if uses and uses <= 0 then return "depleted" end
        -- personagem novo (nao foi quem gravou nem quem recuperou): nao pode gravar
        -- por cima enquanto houver algo para recuperar, senao apaga o personagem antigo
        local snapshot = md[SSJ.KEY_SAVED_XP]
        local myChar = SSJ.getCharID(player)
        local savedChar = md[SSJ.KEY_SAVED_CHAR]
        if type(snapshot) == "table" and myChar and savedChar
            and savedChar ~= myChar and md[SSJ.KEY_RECOVER_CHAR] ~= myChar
            and SSJ.missingXP(player, snapshot, md) > 0 then
            return "recover_first"
        end
        if not SSJ.hasProgress(player, md) then return "no_progress" end
    end
    return nil
end

function SSJ.checkRecover(player, item)
    if not player or not SSJ.isJournal(item) then return "not_found" end
    local md = item:getModData()
    if not SSJ.canRead(player) then return "no_light" end
    if not SSJ.isBound(md) then return "no_snapshot" end
    if not SSJ.isOwner(player, md) then return "not_owner" end
    local uses = SSJ.usesLeft(md)
    if not uses or uses <= 0 then return "depleted" end
    local snapshot = md[SSJ.KEY_SAVED_XP]
    if type(snapshot) ~= "table" then return "no_snapshot" end
    -- so depois de morrer: o personagem atual nao pode ser quem gravou
    -- nem quem fez a ultima recuperacao
    local myChar = SSJ.getCharID(player)
    if myChar then
        if md[SSJ.KEY_SAVED_CHAR] == myChar or md[SSJ.KEY_RECOVER_CHAR] == myChar then
            return "same_char"
        end
    end
    local missing = SSJ.missingXP(player, snapshot, md)
    if missing <= 0 then return "no_diff" end
    return nil
end

-- ---------------------------------------------------------------- receita
-- Ao criar o Diario de Habilidades, ja coloca o nome do jogador.
-- Chamado pelo jogo como OnCreate(craftRecipeData, character).
SSJ_Recipe = SSJ_Recipe or {}

function SSJ_Recipe.onCreate(craftRecipeData, character)
    if not craftRecipeData or not character then return end
    local ok, item = pcall(function() return craftRecipeData:getFirstCreatedItem() end)
    if not ok or not item or not SSJ.isJournal(item) then return end
    local username = SSJ.displayName(character)
    if type(username) ~= "string" or username == "" then return end
    item:setName(SSJ.ownedName(username))
    item:setCustomName(true)
    if isServer() and syncItemFields then
        pcall(function() syncItemFields(character, item) end)
    end
end

return SSJ
