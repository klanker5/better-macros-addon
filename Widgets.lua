local _, ns = ...
local THEME, TOGGLE = ns.THEME, ns.TOGGLE_COLORS
local GOLD = THEME.gold

local WHITE = "Interface\\Buttons\\WHITE8X8"
local BACKDROP = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 }

---------------------------------------------------------------------------
-- Basics
---------------------------------------------------------------------------
function ns.Backdrop(f, bg, border)
    f:SetBackdrop(BACKDROP)
    f:SetBackdropColor(unpack(bg or THEME.bg))
    f:SetBackdropBorderColor(unpack(border or THEME.border))
end

function ns.Panel(parent, bg, border)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    ns.Backdrop(f, bg or THEME.field, border)
    return f
end

function ns.Text(parent, template, text)
    local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    if text then fs:SetText(text) end
    return fs
end

function ns.Line(parent)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetColorTexture(unpack(THEME.border))
    t:SetHeight(1)
    return t
end

---------------------------------------------------------------------------
-- Tooltips
---------------------------------------------------------------------------
function ns.ShowTooltip(self)
    if not (self.tipTitle or self.tipFunc) then return end
    GameTooltip:SetOwner(self, self.tipAnchor or "ANCHOR_RIGHT")
    if self.tipFunc then
        self.tipFunc(self, GameTooltip)
    else
        GameTooltip:SetText(self.tipTitle, GOLD[1], GOLD[2], GOLD[3])
        if self.tipText then GameTooltip:AddLine(self.tipText, 1, 1, 1, true) end
    end
    GameTooltip:Show()
end

function ns.HideTooltip(self)
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

function ns.AttachTooltip(f, title, text)
    f.tipTitle, f.tipText = title, text
    if not f.bmTipHooked then
        f.bmTipHooked = true
        f:HookScript("OnEnter", ns.ShowTooltip)
        f:HookScript("OnLeave", ns.HideTooltip)
    end
end

---------------------------------------------------------------------------
-- Buttons
---------------------------------------------------------------------------
local function Paint(b)
    local p = b.palette
    b:SetBackdropColor(unpack(p.bg))
    if b.hover and b:IsEnabled() then
        b:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1)
    else
        b:SetBackdropBorderColor(unpack(p.border))
    end
    b.text:SetTextColor(unpack(p.text))
end

function ns.Button(parent, label, width, height)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetBackdrop(BACKDROP)
    b.bmTipHooked = true -- tooltips handled by OnEnter below
    b.palette = TOGGLE.off
    b.pad = 16

    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.text:SetPoint("CENTER")
    b.text:SetWordWrap(false)

    b:SetHeight(height or 22)
    b.autoWidth = not width
    if width then b:SetWidth(width) end

    function b:SetLabel(t)
        self.text:SetText(t or "")
        if self.autoWidth then
            self:SetWidth(math.ceil(self.text:GetStringWidth()) + self.pad)
        end
    end

    function b:SetPalette(p)
        self.palette = p
        Paint(self)
    end

    b:SetScript("OnEnter", function(self)
        self.hover = true
        Paint(self)
        ns.ShowTooltip(self)
    end)
    b:SetScript("OnLeave", function(self)
        self.hover = false
        Paint(self)
        ns.HideTooltip(self)
    end)
    b:SetScript("OnEnable", function(self) self:SetAlpha(1); Paint(self) end)
    b:SetScript("OnDisable", function(self) self:SetAlpha(0.4); Paint(self) end)

    b:SetLabel(label)
    Paint(b)
    return b
end

-- Toggle chip.
--   mode "tri": off -> yes -> no -> off   (right-click cycles backwards)
--   mode "sel": off <-> sel
local NEXT = { off = "yes", yes = "no", no = "off" }
local PREV = { off = "no", no = "yes", yes = "off" }

function ns.Toggle(parent, label, mode, height)
    local b = ns.Button(parent, nil, nil, height or 20)
    b.pad = 14
    b:SetLabel(label)
    b.mode = mode or "tri"
    b.state = "off"

    function b:SetState(s)
        self.state = s
        self:SetPalette(TOGGLE[s])
    end

    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(self, button)
        local s
        if self.mode == "tri" then
            s = (button == "RightButton" and PREV or NEXT)[self.state]
        else
            s = (self.state == "sel") and "off" or "sel"
        end
        self:SetState(s)
        if self.onChange then self:onChange(s) end
        if self.hover then ns.ShowTooltip(self) end
    end)
    return b
end

---------------------------------------------------------------------------
-- Edit boxes
---------------------------------------------------------------------------
function ns.EditBox(parent, width, height)
    local e = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    ns.Backdrop(e, THEME.field)
    e:SetFontObject(ChatFontNormal)
    e:SetTextInsets(6, 6, 2, 2)
    e:SetAutoFocus(false)
    e:SetSize(width or 120, height or 22)
    e:SetScript("OnEscapePressed", e.ClearFocus)
    e:SetScript("OnEnterPressed", e.ClearFocus)
    e:SetScript("OnEditFocusGained", function(self) self:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1) end)
    e:SetScript("OnEditFocusLost", function(self)
        self:SetBackdropBorderColor(unpack(THEME.border))
        self:HighlightText(0, 0)
    end)
    return e
end

function ns.Placeholder(e, text)
    local ph = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ph:SetPoint("LEFT", 7, 0)
    ph:SetText(text)
    local function Update()
        ph:SetShown(e:GetText() == "" and not e:HasFocus())
    end
    e:HookScript("OnTextChanged", Update)
    e:HookScript("OnEditFocusGained", Update)
    e:HookScript("OnEditFocusLost", Update)
    Update()
    return ph
end

-- Multi-line editor inside a scroll frame. Returns container, editbox.
function ns.ScrollEditor(parent)
    local box = ns.Panel(parent, THEME.field)
    local sf = CreateFrame("ScrollFrame", nil, box)
    sf:SetPoint("TOPLEFT", 8, -8)
    sf:SetPoint("BOTTOMRIGHT", -14, 8) -- room for the scrollbar

    -- slim scrollbar, only shown when the text is taller than the box
    local bar = CreateFrame("Slider", nil, box)
    bar:SetPoint("TOPRIGHT", -4, -4)
    bar:SetPoint("BOTTOMRIGHT", -4, 4)
    bar:SetWidth(6)
    bar:SetOrientation("VERTICAL")
    bar:SetMinMaxValues(0, 0)
    bar:SetValue(0)
    local track = bar:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(1, 1, 1, 0.04)
    local thumb = bar:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.55)
    thumb:SetSize(6, 28)
    bar:SetThumbTexture(thumb)
    bar:Hide()

    local function SyncBar()
        local range = sf:GetVerticalScrollRange() or 0
        if range <= 0.5 then
            bar:Hide()
            return
        end
        local view = sf:GetHeight()
        -- thumb size shows how much of the macro is visible
        thumb:SetHeight(math.max(16, bar:GetHeight() * view / (view + range)))
        bar:SetMinMaxValues(0, range)
        local v = sf:GetVerticalScroll()
        if math.abs(bar:GetValue() - v) > 0.5 then bar:SetValue(v) end
        bar:Show()
    end
    bar:SetScript("OnValueChanged", function(_, v, userInput)
        if userInput and math.abs(sf:GetVerticalScroll() - v) > 0.5 then
            sf:SetVerticalScroll(v)
        end
    end)
    sf:SetScript("OnScrollRangeChanged", SyncBar)
    sf:SetScript("OnVerticalScroll", SyncBar)
    bar:SetScript("OnSizeChanged", SyncBar)

    local eb = CreateFrame("EditBox", nil, sf)
    eb:SetMultiLine(true)
    eb:SetAutoFocus(false)
    eb:SetFontObject(ChatFontNormal)
    eb:SetSize(100, 100)
    sf:SetScrollChild(eb)

    sf:SetScript("OnSizeChanged", function(_, w) eb:SetWidth(w) end)
    eb:SetScript("OnEscapePressed", eb.ClearFocus)
    eb:SetScript("OnCursorChanged", function(_, _, y, _, h)
        sf:UpdateScrollChildRect()
        local top, view = sf:GetVerticalScroll(), sf:GetHeight()
        y = -y
        if y < top then
            sf:SetVerticalScroll(y)
        elseif y + h > top + view then
            sf:SetVerticalScroll(y + h - view)
        end
    end)
    eb:SetScript("OnEditFocusGained", function() box:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1) end)
    eb:SetScript("OnEditFocusLost", function() box:SetBackdropBorderColor(unpack(THEME.border)) end)

    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local v = self:GetVerticalScroll() - delta * 28
        self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScrollRange(), v)))
    end)

    -- clicking empty space below the text focuses the end of the macro
    box:EnableMouse(true)
    box:SetScript("OnMouseDown", function()
        if not eb.IsEnabled or eb:IsEnabled() then
            eb:SetFocus()
            eb:SetCursorPosition(#(eb:GetText() or ""))
        end
    end)

    box.scroll, box.editBox = sf, eb
    return box, eb
end

---------------------------------------------------------------------------
-- Scroll area (free-form content)
---------------------------------------------------------------------------
function ns.ScrollArea(parent)
    local sf = CreateFrame("ScrollFrame", nil, parent)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(1, 1)
    sf:SetScrollChild(child)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local v = self:GetVerticalScroll() - delta * 32
        self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScrollRange(), v)))
    end)
    sf:SetScript("OnSizeChanged", function(_, w) child:SetWidth(w) end)
    return sf, child
end

---------------------------------------------------------------------------
-- Virtual list with a slim themed scrollbar
--   createRow(list, i) -> row frame
--   updateRow(row, item, index)
---------------------------------------------------------------------------
function ns.List(parent, rowHeight, createRow, updateRow)
    local list = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    ns.Backdrop(list, THEME.field)
    list.rowHeight, list.rows, list.data, list.offset = rowHeight, {}, {}, 0

    local bar = CreateFrame("Slider", nil, list)
    bar:SetPoint("TOPRIGHT", -2, -2)
    bar:SetPoint("BOTTOMRIGHT", -2, 2)
    bar:SetWidth(6)
    bar:SetOrientation("VERTICAL")
    bar:SetValueStep(1)
    bar:SetObeyStepOnDrag(true)
    local track = bar:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(1, 1, 1, 0.04)
    local thumb = bar:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.55)
    thumb:SetSize(6, 28)
    bar:SetThumbTexture(thumb)
    bar:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v + 0.5)
        if v ~= list.offset then
            list.offset = v
            list:Refresh()
        end
    end)
    list.bar = bar

    function list:NumVisible()
        return math.max(1, math.floor((self:GetHeight() - 4) / self.rowHeight))
    end

    function list:MaxOffset()
        return math.max(0, #self.data - self:NumVisible())
    end

    function list:SetOffset(o)
        o = math.max(0, math.min(self:MaxOffset(), o))
        if o ~= self.offset then
            self.offset = o
            self:Refresh()
        end
    end

    function list:SetData(data, keepOffset)
        self.data = data or {}
        if not keepOffset then self.offset = 0 end
        self:Refresh()
    end

    function list:Refresh()
        local n = self:NumVisible()
        for i = #self.rows + 1, n do
            local row = createRow(self, i)
            row:SetHeight(self.rowHeight)
            row:SetPoint("TOPLEFT", 2, -2 - (i - 1) * self.rowHeight)
            row:SetPoint("RIGHT", self.bar, "LEFT", -2, 0)
            self.rows[i] = row
        end
        self.offset = math.max(0, math.min(self:MaxOffset(), self.offset))
        for i, row in ipairs(self.rows) do
            local idx = self.offset + i
            local item = (i <= n) and self.data[idx] or nil
            if item then
                row.index, row.data = idx, item
                updateRow(row, item, idx)
                row:Show()
            else
                row.data = nil
                row:Hide()
            end
        end
        local maxO = self:MaxOffset()
        if maxO > 0 then
            bar:SetMinMaxValues(0, maxO)
            if math.floor(bar:GetValue() + 0.5) ~= self.offset then bar:SetValue(self.offset) end
            bar:Show()
        else
            bar:Hide()
        end
    end

    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(self, delta)
        local step = IsShiftKeyDown() and self:NumVisible() or 3
        self:SetOffset(self.offset - delta * step)
    end)
    list:SetScript("OnSizeChanged", function(self) self:Refresh() end)
    return list
end

---------------------------------------------------------------------------
-- Flow layout: places frames left to right, wrapping at width.
-- Returns the y coordinate below the last row.
---------------------------------------------------------------------------
function ns.Flow(parent, frames, x0, y, width, gap, rowH)
    gap, rowH = gap or 4, rowH or 20
    local x = x0
    for _, f in ipairs(frames) do
        local w = f:GetWidth()
        if x > x0 and x + w > x0 + width then
            x = x0
            y = y - rowH - gap
        end
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
        x = x + w + gap
    end
    return y - rowH - gap
end
