local _, ns = ...
local THEME, HEX = ns.THEME, ns.HEX
local GOLD = THEME.gold

local Commands = {}
ns.Commands = Commands

local function CommandTip(self, tt)
    local e = self.entry
    tt:SetText(e.label, GOLD[1], GOLD[2], GOLD[3])
    tt:AddLine(e.tip, 1, 1, 1, true)
    if e.example then
        tt:AddLine(" ")
        tt:AddLine("Example:", 0.62, 0.58, 0.52)
        for l in e.example:gmatch("[^\n]+") do
            tt:AddLine(l, 0.55, 1, 0.55)
        end
    end
    tt:AddLine(" ")
    local how = (e.kind == "directive" and "Click to put it on the first line.")
        or (e.kind == "inline" and "Click to insert at the cursor.")
        or "Click to insert on a new line."
    tt:AddLine(how, 0.62, 0.58, 0.52, true)
end

function Commands.Build(parent, width)
    local f = CreateFrame("Frame", nil, parent)
    local sf, child = ns.ScrollArea(f)
    sf:SetAllPoints()
    local inner = width - 14

    local y = -2
    for _, group in ipairs(ns.COMMAND_GROUPS) do
        local h = ns.Text(child, "GameFontNormal", group.title)
        h:SetPoint("TOPLEFT", 4, y)
        y = y - 18
        local frames = {}
        for _, entry in ipairs(group.items) do
            local b = ns.Button(child, entry.label, nil, 20)
            b.pad = 14
            b:SetLabel(entry.label)
            b.entry = entry
            b.tipFunc = CommandTip
            b:SetScript("OnClick", function(self) ns.InsertCommand(self.entry) end)
            frames[#frames + 1] = b
        end
        y = ns.Flow(child, frames, 4, y, inner) - 6
    end

    local note = ns.Text(child, "GameFontDisableSmall",
        HEX.muted .. "Tip: build the [conditions] in the Builder tab, and find spell or item names with the search box.|r")
    note:SetPoint("TOPLEFT", 4, y)
    note:SetWidth(inner)
    y = y - 30
    child:SetHeight(-y)
    return f
end
