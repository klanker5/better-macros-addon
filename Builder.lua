local _, ns = ...
local THEME, HEX = ns.THEME, ns.HEX
local GOLD = THEME.gold

local Builder = {}
ns.Builder = Builder

local FOOTER_H = 96
local targetChips, condChips, clauses = {}, {}, {}
local selectedTarget
local preview

---------------------------------------------------------------------------
-- Clause building
---------------------------------------------------------------------------
local function CurrentClause()
    local parts = {}
    if selectedTarget then parts[#parts + 1] = "@" .. selectedTarget end
    for _, chip in ipairs(condChips) do
        if chip.state ~= "off" then
            local key = chip.key
            if chip.valueBox then
                local v = strtrim(chip.valueBox:GetText() or "")
                if v ~= "" then key = key .. ":" .. v end
            end
            parts[#parts + 1] = ((chip.state == "no") and "no" or "") .. key
        end
    end
    if #parts == 0 then return nil end
    return "[" .. table.concat(parts, ",") .. "]"
end

local function UpdatePreview()
    if not preview then return end
    local cur = CurrentClause()
    local done = table.concat(clauses)
    if done == "" and not cur then
        preview:SetText(HEX.muted .. "Pick a target and/or conditions above. Click a condition once for yes, twice for no.|r")
    else
        preview:SetText(HEX.white .. done .. "|r" .. HEX.gold .. (cur or "") .. "|r")
    end
end

local function ResetChips()
    selectedTarget = nil
    for _, c in ipairs(targetChips) do c:SetState("off") end
    for _, c in ipairs(condChips) do c:SetState("off") end
end

local function ResetAll()
    wipe(clauses)
    ResetChips()
    UpdatePreview()
end

---------------------------------------------------------------------------
-- Chip tooltips
---------------------------------------------------------------------------
local function TargetTip(self, tt)
    tt:SetText("@" .. self.key, GOLD[1], GOLD[2], GOLD[3])
    tt:AddLine(self.tip, 1, 1, 1, true)
    tt:AddLine(" ")
    tt:AddLine("Click to select (only one target per clause).", 0.62, 0.58, 0.52, true)
end

local function CondTip(self, tt)
    local key = self.key
    if self.valueBox then key = key .. ":" .. (self.valueBox:GetText() ~= "" and self.valueBox:GetText() or "N") end
    tt:SetText(key, GOLD[1], GOLD[2], GOLD[3])
    tt:AddLine(self.tip, 1, 1, 1, true)
    tt:AddLine(" ")
    tt:AddLine(HEX.good .. "Yes|r  [" .. key .. "]", 1, 1, 1)
    tt:AddLine(HEX.bad .. "No|r   [no" .. key .. "]  " .. (self.noTip or "The opposite."), 1, 1, 1, true)
    tt:AddLine(" ")
    tt:AddLine("Left-click: off > yes > no.  Right-click: backwards.", 0.62, 0.58, 0.52, true)
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------
function Builder.Build(parent, width)
    local f = CreateFrame("Frame", nil, parent)
    local inner = width - 14

    local sf, child = ns.ScrollArea(f)
    sf:SetPoint("TOPLEFT", 0, 0)
    sf:SetPoint("BOTTOMRIGHT", 0, FOOTER_H)

    local y = -2
    local function Header(text, hint)
        local h = ns.Text(child, "GameFontNormal", text)
        h:SetPoint("TOPLEFT", 4, y)
        if hint then
            local s = ns.Text(child, "GameFontDisableSmall", hint)
            s:SetPoint("LEFT", h, "RIGHT", 6, 0)
        end
        y = y - 18
    end

    local function CondChip(def, parentFrame)
        local chip = ns.Toggle(parentFrame or child, def.key, "tri")
        chip.key, chip.tip, chip.noTip = def.key, def.tip, def.noTip
        chip.tipFunc = CondTip
        chip.onChange = UpdatePreview
        condChips[#condChips + 1] = chip
        return chip
    end

    -- Targets
    Header("Target", "@unit")
    local frames = {}
    for _, def in ipairs(ns.TARGETS) do
        local chip = ns.Toggle(child, def.key, "sel")
        chip.key, chip.tip = def.key, def.tip
        chip.tipFunc = TargetTip
        chip.onChange = function(self, s)
            if s == "sel" then
                for _, other in ipairs(targetChips) do
                    if other ~= self then other:SetState("off") end
                end
                selectedTarget = self.key
            else
                selectedTarget = nil
            end
            UpdatePreview()
        end
        targetChips[#targetChips + 1] = chip
        frames[#frames + 1] = chip
    end
    y = ns.Flow(child, frames, 4, y, inner) - 4

    local function Section(title, hint, defs)
        Header(title, hint)
        local list = {}
        for _, def in ipairs(defs) do list[#list + 1] = CondChip(def) end
        y = ns.Flow(child, list, 4, y, inner) - 4
    end

    Section("Unit checks", "about the @unit", ns.UNIT_CONDITIONS)
    Section("Modifiers", "keys held", ns.MODIFIERS)
    Section("Player state", "about you", ns.PLAYER_CONDITIONS)

    -- Parameter chips: toggle + value box
    Header("With a value", "key:value")
    frames = {}
    for _, def in ipairs(ns.PARAMS) do
        local holder = CreateFrame("Frame", nil, child)
        local chip = CondChip(def, holder)
        chip:SetPoint("LEFT")
        local vb = ns.EditBox(holder, 62, 20)
        vb:SetFontObject(GameFontHighlightSmall)
        vb:SetPoint("LEFT", chip, "RIGHT", 2, 0)
        vb:SetText(def.default or "")
        vb:SetCursorPosition(0)
        vb:HookScript("OnTextChanged", function(self, user)
            if user and chip.state == "off" and self:GetText() ~= "" then chip:SetState("yes") end
            UpdatePreview()
        end)
        chip.valueBox = vb
        holder:SetSize(chip:GetWidth() + 64, 20)
        frames[#frames + 1] = holder
    end
    y = ns.Flow(child, frames, 4, y, inner) - 4
    child:SetHeight(-y + 8)

    -- Footer: preview + actions
    local footer = CreateFrame("Frame", nil, f)
    footer:SetPoint("BOTTOMLEFT")
    footer:SetPoint("BOTTOMRIGHT")
    footer:SetHeight(FOOTER_H - 6)

    local pbox = ns.Panel(footer, THEME.field)
    pbox:SetPoint("TOPLEFT", 0, 0)
    pbox:SetPoint("TOPRIGHT", 0, 0)
    pbox:SetHeight(50)
    preview = ns.Text(pbox, "GameFontHighlight")
    preview:SetPoint("TOPLEFT", 6, -6)
    preview:SetPoint("BOTTOMRIGHT", -6, 6)
    preview:SetJustifyV("TOP")

    local bw = (width - 12) / 4
    local insert = ns.Button(footer, "Insert", bw, 26)
    insert:SetPoint("BOTTOMLEFT", 0, 0)
    insert:SetPalette(ns.TOGGLE_COLORS.yes)
    ns.AttachTooltip(insert, "Insert at cursor",
        "Adds the conditional to the macro. On an empty line it starts a /cast for you; after a spell name it adds a new ; alternative.")
    insert:SetScript("OnClick", function()
        local full = table.concat(clauses) .. (CurrentClause() or "")
        if full == "" then
            ns.Print("Pick a target or a condition first.")
            return
        end
        ns.InsertConditional(full)
        ResetAll()
    end)

    local add = ns.Button(footer, "+ Clause", bw, 26)
    add:SetPoint("LEFT", insert, "RIGHT", 4, 0)
    ns.AttachTooltip(add, "Add another clause",
        "Locks in the current clause and starts a new one. The game checks clauses left to right and uses the first that is true, e.g. [@mouseover,help][@player].")
    add:SetScript("OnClick", function()
        local cur = CurrentClause()
        if not cur then
            ns.Print("The current clause is empty.")
            return
        end
        clauses[#clauses + 1] = cur
        ResetChips()
        UpdatePreview()
    end)

    local fallback = ns.Button(footer, "+ [ ]", bw, 26)
    fallback:SetPoint("LEFT", add, "RIGHT", 4, 0)
    ns.AttachTooltip(fallback, "Add a fallback []",
        "An empty clause is always true. Put it last so the spell still goes to your normal target when nothing else matched.")
    fallback:SetScript("OnClick", function()
        local cur = CurrentClause()
        if cur then clauses[#clauses + 1] = cur end
        clauses[#clauses + 1] = "[]"
        ResetChips()
        UpdatePreview()
    end)

    local reset = ns.Button(footer, "Reset", bw, 26)
    reset:SetPoint("LEFT", fallback, "RIGHT", 4, 0)
    ns.AttachTooltip(reset, "Reset", "Clears all chips and clauses.")
    reset:SetScript("OnClick", ResetAll)

    UpdatePreview()
    return f
end
