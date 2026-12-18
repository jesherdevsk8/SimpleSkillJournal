-- SimpleSkillJournal - acao com barra de progresso (padrao vanilla B42)
-- No MP o jogo recria esta acao no servidor e roda complete() la.
require "TimedActions/ISBaseTimedAction"
local SSJ = require "SimpleSkillJournal_Shared"

SSJ_JournalAction = ISBaseTimedAction:derive("SSJ_JournalAction")

-- ~60 unidades por segundo em velocidade normal: 3600 = ~1 minuto
SSJ_JournalAction.DURATION = 3600

function SSJ_JournalAction:isValid()
    if not self.item then return false end
    -- igual ao "Ler" do jogo base: escureceu no meio, para com o aviso vermelho
    if self.character:tooDarkToRead() then
        if HaloTextHelper then
            HaloTextHelper.addBadText(self.character, getText("ContextMenu_TooDark"))
        end
        return false
    end
    -- motorista com o carro andando nao pode
    local vehicle = self.character:getVehicle()
    if vehicle and vehicle:isDriver(self.character) and vehicle:isEngineRunning()
        and vehicle:getSpeed2D() ~= 0 then
        return false
    end
    if isClient() then
        return self.character:getInventory():containsID(self.item:getID())
    end
    return self.character:getInventory():contains(self.item)
end

function SSJ_JournalAction:isValidStart()
    -- as opcoes ja ficam vermelhas no menu; aqui so garante (sem aviso extra)
    if not SSJ.canRead(self.character) then return false end
    if self.mode == "save" then
        return SSJ.hasSurfaceNearby(self.character)
    end
    return true
end

function SSJ_JournalAction:update()
    self.item:setJobDelta(self:getJobDelta())
end

function SSJ_JournalAction:start()
    if self.mode == "save" then
        self.item:setJobType(getText("IGUI_SSJ_JobSave"))
    else
        self.item:setJobType(getText("IGUI_SSJ_JobRecover"))
    end
    self.item:setJobDelta(0.0)
    self:setAnimVariable("ReadType", "book")
    self:setOverrideHandModels(nil, self.item)
    self:setActionAnim(CharacterActionAnims.Read)
end

function SSJ_JournalAction:stop()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.stop(self)
end

function SSJ_JournalAction:perform()
    self.item:setJobDelta(0.0)
    ISBaseTimedAction.perform(self)
end

-- Roda no servidor (MP) ou localmente (solo), ao terminar a barra.
function SSJ_JournalAction:complete()
    if SSJ_Server and SSJ_Server.handle then
        SSJ_Server.handle(self.character, self.mode, self.item)
    end
    return true
end

function SSJ_JournalAction:getDuration()
    if self.character:isTimedActionInstant() then
        return 1
    end
    local time = SSJ_JournalAction.DURATION
    -- mesmos multiplicadores do "Ler" do jogo base
    if CharacterTrait then
        if CharacterTrait.FAST_READER and self.character:hasTrait(CharacterTrait.FAST_READER) then
            time = time * 0.7   -- Leitura Dinamica: ~42s
        end
        if CharacterTrait.SLOW_READER and self.character:hasTrait(CharacterTrait.SLOW_READER) then
            time = time * 1.3   -- Leitura Lenta: ~78s
        end
    end
    return time
end

function SSJ_JournalAction:new(character, item, mode)
    local o = ISBaseTimedAction.new(self, character)
    o.item = item
    o.mode = mode
    o.stopOnWalk = true
    o.stopOnRun = true
    o.ignoreHandsWounds = true
    o.maxTime = o:getDuration()
    return o
end
