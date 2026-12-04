local _, ns = ...
local THEME, TOGGLE = ns.THEME, ns.TOGGLE_COLORS
local GOLD = THEME.gold

local Picker = {}
ns.IconPicker = Picker

local COLS, SIZE, GAP, ROWS = 10, 34, 3, 8
local icons, frame, callback, current

local function Tex(ic)
    if type(ic) == "string" and not ic:find("[\\/]") then
        return "Interface\\Icons\\" .. ic
    end
    return ic
end

local function LoadIcons()
    icons = { ns.DYNAMIC_ICON }
    -- Same source Blizzard's own icon selector uses
    if IconDataProviderMixin and CreateAndInitFromMixin then
        local ok, provider = pcall(CreateAndInitFromMixin, IconDataProviderMixin,
            IconDataProviderExtraType and IconDataProviderExtraType.None)
        if ok and provider and provider.GetNumIcons then
            for i = 1, provider:GetNumIcons() do
                local ic = provider:GetIconByIndex(i)
                if ic and ic ~= ns.DYNAMIC_ICON then icons[#icons + 1] = ic end
            end
            if provider.Release then provider:Release() end
        end
    end
    -- Older fallback
    if #icons <= 1 then
        local t = {}
        if GetMacroIcons then GetMacroIcons(t) end
        if GetMacroItemIcons then GetMacroItemIcons(t) end
        for _, ic in ipairs(t) do icons[#icons + 1] = ic end
    end
end

local function PaintCell(b)
    if b.hover then
        b:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1)
    elseif b.selected then
        b:SetBackdropBorderColor(unpack(TOGGLE.sel.border))
    else
        b:SetBackdropBorderColor(unpack(THEME.border))
    end
end

local function Choose(ic)
    if callback then callback(ic) end
    Picker.Hide()
end

local function CreateRow(list)
    local row = CreateFrame("Frame", nil, list)
    row.cells = {}
    for c = 1, COLS do
        local b = CreateFrame("Button", nil, row, "BackdropTemplate")
        b:SetSize(SIZE, SIZE)
        b:SetPoint("LEFT", (c - 1) * (SIZE + GAP), 0)
        ns.Backdrop(b, THEME.field)
        b.tex = b:CreateTexture(nil, "ARTWORK")
        b.tex:SetPoint("TOPLEFT", 2, -2)
        b.tex:SetPoint("BOTTOMRIGHT", -2, 2)
        b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b:SetScript("OnEnter", function(self)
            self.hover = true
            PaintCell(self)
            if self.icon == ns.DYNAMIC_ICON then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText("Dynamic icon", GOLD[1], GOLD[2], GOLD[3])
                GameTooltip:AddLine("With #showtooltip, the macro shows the icon of whatever it would cast right now.", 1, 1, 1, true)
                GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave", function(self)
            self.hover = false
            PaintCell(self)
            GameTooltip:Hide()
        end)
        b:SetScript("OnClick", function(self) Choose(self.icon) end)
        row.cells[c] = b
    end
    return row
end

local function UpdateRow(row, rowIndex)
    for c = 1, COLS do
        local b = row.cells[c]
        local ic = icons[(rowIndex - 1) * COLS + c]
        if ic then
            b.icon = ic
            b.tex:SetTexture(Tex(ic))
            b.selected = (ic == current)
            PaintCell(b)
            b:Show()
        else
            b:Hide()
        end
    end
end

local function IconFromName(text)
    text = strtrim(text or "")
    if text == "" then return nil end
    local tex = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(text)
    if not tex and C_Item and C_Item.GetItemInfo then
        tex = select(10, C_Item.GetItemInfo(text))
    end
    return tex
end

local function Build(parent)
    local w = COLS * (SIZE + GAP) + 26
    local h = ROWS * (SIZE + GAP) + 100
    frame = ns.Panel(parent, THEME.bg)
    frame:SetSize(w, h)
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:Hide()

    local title = ns.Text(frame, "GameFontNormal", "Choose an icon")
    title:SetPoint("TOPLEFT", 10, -9)

    local close = ns.Button(frame, "X", 20, 18)
    close:SetPoint("TOPRIGHT", -6, -6)
    close:SetScript("OnClick", Picker.Hide)

    local label = ns.Text(frame, "GameFontDisableSmall", "Use the icon of a spell or item:")
    label:SetPoint("TOPLEFT", 10, -32)
    local box = ns.EditBox(frame, w - 90, 22)
    box:SetPoint("TOPLEFT", 10, -46)
    ns.Placeholder(box, "Spell or item name, then Enter")
    local apply = ns.Button(frame, "Use", 60, 22)
    apply:SetPoint("LEFT", box, "RIGHT", 6, 0)
    local function Apply()
        local tex = IconFromName(box:GetText())
        if tex then
            box:SetText("")
            box:ClearFocus()
            Choose(tex)
        else
            ns.Print("No spell or item icon found for '" .. (box:GetText() or "") .. "'.")
        end
    end
    box:SetScript("OnEnterPressed", Apply)
    apply:SetScript("OnClick", Apply)

    local list = ns.List(frame, SIZE + GAP, CreateRow, function(row, item) UpdateRow(row, item) end)
    list:SetPoint("TOPLEFT", 8, -76)
    list:SetPoint("BOTTOMRIGHT", -8, 8)
    frame.list = list
end

function Picker.Open(anchor, cur, cb)
    if not frame then Build(ns.UI.frame) end
    if not icons then LoadIcons() end
    current, callback = cur, cb
    local rows = {}
    for i = 1, math.ceil(#icons / COLS) do rows[i] = i end
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
    frame:Show()
    frame.list:SetData(rows)
end

function Picker.Toggle(anchor, cur, cb)
    if frame and frame:IsShown() then Picker.Hide() else Picker.Open(anchor, cur, cb) end
end

function Picker.Hide()
    if frame then frame:Hide() end
end
