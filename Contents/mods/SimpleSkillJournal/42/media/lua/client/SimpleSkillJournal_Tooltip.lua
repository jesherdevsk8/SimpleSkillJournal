-- SimpleSkillJournal - resumo ao passar o mouse no Diario de Habilidades
-- Desenha uma caixinha logo abaixo do tooltip vanilla, com o mesmo fundo/borda.
-- So calcula quando o mouse esta em cima do diario (nada roda em segundo plano).
require "ISUI/ISToolTipInv"
local SSJ = require "SimpleSkillJournal_Shared"

local SKILLS_PER_LINE = 3
local PAD = 6

-- A data e gravada como "DD/MM/AAAA" (todas as versoes). Aqui ela e mostrada no
-- formato do idioma: IGUI_SSJ_DateFormat recebe %1 = dia, %2 = mes, %3 = ano.
local function formatDate(saved)
    local d, m, y = tostring(saved):match("^(%d+)/(%d+)/(%d+)$")
    if not d then return tostring(saved) end
    local text = getText("IGUI_SSJ_DateFormat", d, m, y)
    if type(text) ~= "string" or text:find("IGUI_SSJ_DateFormat", 1, true) then
        return tostring(saved)
    end
    return text
end

local function buildLines(item)
    local md = item:getModData()
    local lines = {}
    if not SSJ.isBound(md) or type(md[SSJ.KEY_SAVED_XP]) ~= "table" then
        table.insert(lines, { text = getText("IGUI_SSJ_TT_Blank"), r = 1, g = 0.6, b = 0.3 })
        return lines
    end

    local date = md[SSJ.KEY_SAVED_DATE]
    local days = tonumber(md[SSJ.KEY_SAVED_DAYS])
    local head = getText("IGUI_SSJ_TT_SavedYes")
    if date then
        if days then
            head = getText("IGUI_SSJ_TT_SavedOnDays", formatDate(date), tostring(days))
        else
            head = getText("IGUI_SSJ_TT_SavedOn", formatDate(date))
        end
    end
    table.insert(lines, { text = head, r = 0.5, g = 1, b = 0.5 })

    local uses = SSJ.usesLeft(md) or 0
    table.insert(lines, { text = getText("IGUI_SSJ_TT_UsesLeft", tostring(uses)), r = 1, g = 1, b = 0.8 })

    -- habilidades gravadas, maior nivel primeiro
    local list = {}
    local levels = md[SSJ.KEY_SAVED_LEVELS]
    for perkID, xp in pairs(md[SSJ.KEY_SAVED_XP]) do
        local perk = Perks.FromString(perkID)
        if perk then
            local lvl = type(levels) == "table" and tonumber(levels[perkID]) or nil
            if lvl == nil or lvl > 0 then
                table.insert(list, { name = perk:getName(), lvl = lvl })
            end
        end
    end
    table.sort(list, function(a, b)
        if (a.lvl or 0) ~= (b.lvl or 0) then return (a.lvl or 0) > (b.lvl or 0) end
        return tostring(a.name) < tostring(b.name)
    end)

    if #list == 0 then
        table.insert(lines, { text = getText("IGUI_SSJ_TT_NoSkills"), r = 0.8, g = 0.8, b = 0.8 })
        return lines
    end
    local row = {}
    for i, s in ipairs(list) do
        table.insert(row, s.lvl and (tostring(s.name) .. " " .. tostring(s.lvl)) or tostring(s.name))
        if #row == SKILLS_PER_LINE or i == #list then
            table.insert(lines, { text = table.concat(row, "  |  "), r = 0.9, g = 0.9, b = 0.9 })
            row = {}
        end
    end
    return lines
end

local original_render = ISToolTipInv.render
function ISToolTipInv:render()
    original_render(self)
    if not self.item or not SSJ.isJournal(self.item) then return end
    if ISContextMenu.instance and ISContextMenu.instance.visibleCheck then return end

    local ok, lines = pcall(buildLines, self.item)
    if not ok or not lines or #lines == 0 then return end

    local font = UIFont.Small
    local tm = getTextManager()
    local lh = tm:getFontHeight(font)
    local w = self.width
    for _, l in ipairs(lines) do
        w = math.max(w, tm:MeasureStringX(font, l.text) + PAD * 2)
    end
    local h = #lines * lh + PAD * 2
    local y = self.height
    -- se nao couber embaixo da tela, desenha em cima do tooltip
    if self:getY() + y + h > getCore():getScreenHeight() then
        y = -h
    end

    local bg, bc = self.backgroundColor, self.borderColor
    self:drawRect(0, y, w, h, bg.a, bg.r, bg.g, bg.b)
    self:drawRectBorder(0, y, w, h, bc.a, bc.r, bc.g, bc.b)
    for i, l in ipairs(lines) do
        self:drawText(l.text, PAD, y + PAD + (i - 1) * lh, l.r, l.g, l.b, 1, font)
    end
end
