local _, ns = ...
local THEME, TOGGLE, C, HEX = ns.THEME, ns.TOGGLE_COLORS, ns.COLORS, ns.HEX
local GOLD = THEME.gold

local W, H = 1212, 736
local PAD = 10
local TOP = -42
local LEFT_W, MID_W = 278, 475
local MID_X = PAD + LEFT_W + PAD
local RIGHT_X = MID_X + MID_W + PAD
local RIGHT_W = W - RIGHT_X - PAD

local UI = {}
ns.UI = UI

local state = { perChar = false, selected = nil, icon = nil, dirty = false }
ns.state = state

local RefreshList, LoadSelected, UpdateButtons, ScrollToSelected

---------------------------------------------------------------------------
-- Dirty state / saving
---------------------------------------------------------------------------
local function SetDirty(d)
    state.dirty = d and state.selected ~= nil
    if UI.dirtyText then UI.dirtyText:SetShown(state.dirty) end
    UpdateButtons()
end

function ns.MarkDirty()
    if state.selected and not state.dirty then SetDirty(true) end
end

function ns.SaveCurrent()
    if not state.selected or not state.dirty then return true end
    if InCombatLockdown() then
        ns.Print("Macros can't be saved in combat. Your edits are kept; save after combat.")
        return false
    end
    local name = strtrim(UI.name:GetText() or "")
    if name == "" then name = "Unnamed" end
    local newIndex = EditMacro(state.selected, name, state.icon or ns.DYNAMIC_ICON, UI.editor:GetText() or "")
    if newIndex and newIndex > 0 then state.selected = newIndex end
    SetDirty(false)
    RefreshList()
    ScrollToSelected()
    return true
end

function ns.UpdateCounter()
    if not UI.counter then return end
    local n = UI.editor:GetNumLetters() or 0
    local col = (n >= ns.MAX_LEN and C.bad) or (n >= ns.MAX_LEN - 25 and C.warn) or C.muted
    UI.counter:SetTextColor(col[1], col[2], col[3])
    UI.counter:SetText(("%d / %d"):format(n, ns.MAX_LEN))
end

function ns.FlashCounter()
    if not UI.counter then return end
    UI.counter:SetTextColor(C.bad[1], C.bad[2], C.bad[3])
    C_Timer.After(1.2, ns.UpdateCounter)
end

---------------------------------------------------------------------------
-- Selection
---------------------------------------------------------------------------
LoadSelected = function()
    local name, icon, body
    if state.selected then name, icon, body = GetMacroInfo(state.selected) end
    if not name then state.selected = nil end
    local has = state.selected ~= nil

    state.icon = icon
    UI.name:SetText(name or "")
    UI.name:SetEnabled(has)
    UI.editor:SetText(body or "")
    UI.editor:SetEnabled(has)
    UI.editor:SetCursorPosition(0)
    UI.editor:ClearFocus()
    UI.editor.touched = false
    UI.editorBox.scroll:SetVerticalScroll(0)
    UI.iconTex:SetTexture(icon or ns.DYNAMIC_ICON)
    UI.iconTex:SetDesaturated(not has)
    UI.iconBtn:SetEnabled(has)
    UI.emptyText:SetShown(not has)
    UI.kindText:SetText(has and (ns.IsCharMacro(state.selected) and "Character macro" or "General macro") or "")
    ns.IconPicker.Hide()
    SetDirty(false)
    ns.UpdateCounter()
end

function ns.SelectMacro(index)
    if index == state.selected then return end
    if state.dirty then
        local tName, _, tBody = GetMacroInfo(index)
        if not ns.SaveCurrent() then return end
        local n2, _, b2 = GetMacroInfo(index)
        if n2 ~= tName or b2 ~= tBody then
            index = ns.FindMacro(tName, tBody, ns.IsCharMacro(index)) or index
        end
    end
    state.selected = index
    LoadSelected()
    RefreshList()
end

function ns.SelectTab(perChar)
    if perChar == state.perChar then return end
    if not ns.SaveCurrent() then return end
    state.perChar = perChar
    local list = ns.GetMacros(perChar)
    state.selected = list[1] and list[1].index or nil
    UI.list.offset = 0
    LoadSelected()
    RefreshList()
end

ScrollToSelected = function()
    local list = UI.list
    if not list then return end
    for i, d in ipairs(list.data) do
        if d.index == state.selected then
            local vis = list:NumVisible()
            if i <= list.offset then
                list:SetOffset(i - 1)
            elseif i > list.offset + vis then
                list:SetOffset(i - vis)
            end
            return
        end
    end
end

local function NewMacro()
    if InCombatLockdown() then return ns.Print("Can't create macros in combat.") end
    if not ns.SaveCurrent() then return end
    local numAcc, numChar = GetNumMacros()
    if (state.perChar and numChar >= ns.CharMax()) or (not state.perChar and numAcc >= ns.AccountMax()) then
        return ns.Print("No free macro slots left in this tab.")
    end
    local index = CreateMacro("New Macro", ns.DYNAMIC_ICON, "", state.perChar or nil)
    if not index then return end
    state.selected = index
    LoadSelected()
    RefreshList()
    ScrollToSelected()
    UI.name:SetFocus()
    UI.name:HighlightText()
end

local function DeleteMacroAt(index)
    if InCombatLockdown() then return ns.Print("Can't delete macros in combat.") end
    local pos = 1
    for i, d in ipairs(UI.list.data) do
        if d.index == index then pos = i break end
    end
    if state.selected and index ~= state.selected then
        -- deleting another macro from its row: keep the current one and its
        -- unsaved edits; later macros in the same bank shift down by one
        DeleteMacro(index)
        if state.selected > index and ns.IsCharMacro(state.selected) == ns.IsCharMacro(index) then
            state.selected = state.selected - 1
        end
        RefreshList()
        return
    end
    DeleteMacro(index)
    state.dirty = false
    local list = ns.GetMacros(state.perChar)
    local pick = list[math.min(pos, #list)]
    state.selected = pick and pick.index or nil
    LoadSelected()
    RefreshList()
end

StaticPopupDialogs.BETTERMACROS_DELETE = {
    text = "Delete the macro \"%s\"?",
    button1 = YES or "Yes",
    button2 = NO or "No",
    OnAccept = function(_, data) DeleteMacroAt(data) end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

---------------------------------------------------------------------------
-- List
---------------------------------------------------------------------------
local function PaintRow(row)
    local selected = row.data and row.data.index == state.selected
    if selected then
        row:SetBackdropColor(unpack(TOGGLE.sel.bg))
        row:SetBackdropBorderColor(unpack(TOGGLE.sel.border))
    elseif row.hover then
        row:SetBackdropColor(1, 1, 1, 0.06)
        row:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.5)
    else
        row:SetBackdropColor(0, 0, 0, 0)
        row:SetBackdropBorderColor(0, 0, 0, 0)
    end
end

---------------------------------------------------------------------------
-- Copy window (addons can't write to the clipboard: show the text
-- pre-selected so Ctrl+C copies it, then close automatically)
---------------------------------------------------------------------------
local copyFrame

local function BuildCopyFrame()
    local f = ns.Panel(UIParent, THEME.bg)
    f:SetSize(380, 240)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:Hide()

    f.title = ns.Text(f, "GameFontNormal")
    f.title:SetPoint("TOPLEFT", 12, -10)
    f.title:SetPoint("RIGHT", -12, 0)
    f.title:SetWordWrap(false)
    local hint = ns.Text(f, "GameFontDisableSmall", "Press Ctrl+C to copy. Esc closes.")
    hint:SetPoint("TOPLEFT", 12, -28)

    local box, eb = ns.ScrollEditor(f)
    box:SetPoint("TOPLEFT", 10, -46)
    box:SetPoint("BOTTOMRIGHT", -10, 42)
    f.editor = eb

    local close = ns.Button(f, "Close", 90, 24)
    close:SetPoint("BOTTOMRIGHT", -10, 10)
    close:SetScript("OnClick", function() f:Hide() end)

    -- read-only: undo any typing and keep everything selected
    eb:SetScript("OnTextChanged", function(self, user)
        if user then
            self:SetText(f.text or "")
            self:HighlightText()
        end
    end)
    eb:HookScript("OnEditFocusGained", function(self) self:HighlightText() end)
    eb:SetScript("OnEscapePressed", function() f:Hide() end)
    eb:SetScript("OnKeyDown", function(_, key)
        if key == "C" and IsControlKeyDown() then
            C_Timer.After(0.05, function() f:Hide() end)
        end
    end)
    f:SetScript("OnHide", function() eb:ClearFocus() end)
    return f
end

function ns.ShowCopy(name, text)
    copyFrame = copyFrame or BuildCopyFrame()
    copyFrame.name, copyFrame.text = name, text or ""
    copyFrame.title:SetText("Share: " .. (name or "macro"))
    copyFrame:ClearAllPoints()
    copyFrame:SetPoint("CENTER", UI.frame or UIParent, "CENTER")
    copyFrame.editor:SetText(copyFrame.text)
    copyFrame:Show()
    copyFrame.editor:SetFocus()
    copyFrame.editor:HighlightText()
end

function ns.HideCopy()
    if copyFrame then copyFrame:Hide() end
end

local function ShareMacro(m)
    if not m then return end
    -- the selected macro shares what's in the editor, unsaved edits included
    local text = m.body or ""
    if m.index == state.selected and UI.editor then text = UI.editor:GetText() or text end
    if text == "" then return ns.Print("\"" .. m.name .. "\" is empty.") end
    ns.ShowCopy(m.name, text)
end

local function ShowRowTooltip(row)
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(row.data.name, GOLD[1], GOLD[2], GOLD[3])
    local body = (row.data.body or ""):gsub("|", "||")
    if body ~= "" then GameTooltip:AddLine(body, 0.85, 0.85, 0.85, true) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Drag onto an action bar to place it.", C.muted[1], C.muted[2], C.muted[3])
    GameTooltip:Show()
end

-- Hover state covers the row and its share/delete buttons.
local function UpdateRowHover(row)
    local over = row.data ~= nil and row:IsMouseOver()
    row.hover = over
    row.share:SetShown(over)
    row.del:SetShown(over)
    row.del:SetEnabled(not InCombatLockdown())
    row.del.tex:SetDesaturated(InCombatLockdown())
    row.name:SetPoint("RIGHT", over and -50 or -4, 0)
    PaintRow(row)
end

local function RowButton(row, texture, title, text)
    local b = CreateFrame("Button", nil, row)
    b:SetSize(18, 18)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetAllPoints()
    b.tex:SetTexture(texture)
    b.tex:SetAlpha(0.75)
    b:SetScript("OnEnter", function(self)
        self.tex:SetAlpha(1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, GOLD[1], GOLD[2], GOLD[3])
        GameTooltip:AddLine(text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self)
        self.tex:SetAlpha(0.75)
        UpdateRowHover(row)
        if row.hover then ShowRowTooltip(row) else GameTooltip:Hide() end
    end)
    b:Hide()
    return b
end

local function CreateMacroRow(list)
    local row = CreateFrame("Button", nil, list, "BackdropTemplate")
    ns.Backdrop(row, { 0, 0, 0, 0 }, { 0, 0, 0, 0 })
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(20, 20)
    row.icon:SetPoint("LEFT", 4, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.name = ns.Text(row, "GameFontHighlight")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.name:SetPoint("RIGHT", -4, 0)
    row.name:SetWordWrap(false)

    row.del = RowButton(row, "Interface\\Buttons\\UI-GroupLoot-Pass-Up",
        "Delete", "Delete this macro (asks first).")
    row.del:SetPoint("RIGHT", -4, 0)
    row.del:SetScript("OnClick", function()
        local m = row.data
        if not m then return end
        if InCombatLockdown() then return ns.Print("Can't delete macros in combat.") end
        StaticPopup_Show("BETTERMACROS_DELETE", m.name, nil, m.index)
    end)

    row.share = RowButton(row, "Interface\\Buttons\\UI-GuildButton-PublicNote-Up",
        "Share", "Show the macro text ready to copy with Ctrl+C.")
    row.share:SetPoint("RIGHT", row.del, "LEFT", -4, 0)
    row.share:SetScript("OnClick", function() ShareMacro(row.data) end)

    row:RegisterForDrag("LeftButton")
    row:SetScript("OnClick", function(self) ns.SelectMacro(self.data.index) end)
    row:SetScript("OnDragStart", function(self)
        if self.data and not InCombatLockdown() then PickupMacro(self.data.index) end
    end)
    row:SetScript("OnEnter", function(self)
        UpdateRowHover(self)
        ShowRowTooltip(self)
    end)
    row:SetScript("OnLeave", function(self)
        UpdateRowHover(self)
        if not self.hover then GameTooltip:Hide() end
    end)
    return row
end

local function UpdateMacroRow(row, m)
    row.icon:SetTexture(m.icon or ns.DYNAMIC_ICON)
    row.name:SetText(m.name)
    -- the list scrolls under a still mouse, so re-check the hover buttons
    UpdateRowHover(row)
end

RefreshList = function()
    if not UI.frame then return end
    local list, numAcc, numChar = ns.GetMacros(state.perChar)
    UI.list:SetData(list, true)
    UI.tabGeneral:SetLabel(("General  %d/%d"):format(numAcc, ns.AccountMax()))
    UI.tabChar:SetLabel(("Character  %d/%d"):format(numChar, ns.CharMax()))
    UI.tabGeneral:SetPalette(state.perChar and TOGGLE.off or TOGGLE.sel)
    UI.tabChar:SetPalette(state.perChar and TOGGLE.sel or TOGGLE.off)
    UI.listEmpty:SetShown(#list == 0)
    UpdateButtons()
end

UpdateButtons = function()
    if not UI.frame then return end
    local combat = InCombatLockdown()
    local has = state.selected ~= nil
    UI.save:SetEnabled(has and state.dirty and not combat)
    UI.save:SetPalette((has and state.dirty) and TOGGLE.sel or TOGGLE.off)
    UI.revert:SetEnabled(has and state.dirty)
    UI.delete:SetEnabled(has and not combat)
    UI.new:SetEnabled(not combat)
    UI.combatText:SetShown(combat)
end

---------------------------------------------------------------------------
-- Right side tabs
---------------------------------------------------------------------------
function ns.SelectRightTab(tab)
    tab = (tab == "commands") and "commands" or "builder"
    ns.db.rightTab = tab
    UI.builder:SetShown(tab == "builder")
    UI.commands:SetShown(tab == "commands")
    UI.tabBuilder:SetPalette(tab == "builder" and TOGGLE.sel or TOGGLE.off)
    UI.tabCommands:SetPalette(tab == "commands" and TOGGLE.sel or TOGGLE.off)
end

function ns.RefreshReplaceToggle()
    if UI.replace then
        UI.replace:SetPalette(ns.db.replaceBlizzard and TOGGLE.yes or TOGGLE.no)
    end
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------
local function Build()
    local f = CreateFrame("Frame", "BetterMacrosFrame", UIParent, "BackdropTemplate")
    UI.frame = f
    f:SetSize(W, H)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local p, _, rp, x, y = self:GetPoint()
        ns.db.point = { p, rp, x, y }
    end)
    ns.Backdrop(f, THEME.bg, THEME.border)
    local pt = ns.db.point
    if pt then f:SetPoint(pt[1], UIParent, pt[2], pt[3], pt[4]) else f:SetPoint("CENTER") end
    f:Hide()
    tinsert(UISpecialFrames, "BetterMacrosFrame")

    -- Title bar -----------------------------------------------------------
    local logo = f:CreateTexture(nil, "ARTWORK")
    logo:SetSize(22, 22)
    logo:SetPoint("TOPLEFT", 10, -6)
    logo:SetTexture(ns.ICON)
    local title = ns.Text(f, "GameFontNormalLarge", "Better Macros")
    title:SetPoint("LEFT", logo, "RIGHT", 6, 0)
    local ver = ns.Text(f, "GameFontDisableSmall", "v" .. ns.VERSION)
    ver:SetPoint("BOTTOMLEFT", title, "BOTTOMRIGHT", 6, 1)

    local close = ns.Button(f, "X", 24, 20)
    close:SetPoint("TOPRIGHT", -8, -7)
    close:SetScript("OnClick", function() f:Hide() end)
    ns.AttachTooltip(close, "Close", "Unsaved changes are saved automatically.")

    local blizz = ns.Button(f, "Blizzard UI", nil, 20)
    blizz:SetPoint("RIGHT", close, "LEFT", -6, 0)
    blizz:SetScript("OnClick", function()
        ns.SaveCurrent()
        ns.OpenBlizzard()
    end)
    ns.AttachTooltip(blizz, "Open Blizzard's macro window", "Opens the default macro window once. Also available with /bmacro blizz.")

    local replace = ns.Button(f, "Replace Blizzard UI", nil, 20)
    replace:SetPoint("RIGHT", blizz, "LEFT", -6, 0)
    UI.replace = replace
    replace:SetScript("OnClick", function(self)
        ns.db.replaceBlizzard = not ns.db.replaceBlizzard
        ns.RefreshReplaceToggle()
        ns.ShowTooltip(self)
    end)
    replace.tipFunc = function(_, tt)
        tt:SetText("Replace Blizzard UI", GOLD[1], GOLD[2], GOLD[3])
        if ns.db.replaceBlizzard then
            tt:AddLine(HEX.good .. "ON|r: /macro and the game menu open Better Macros.", 1, 1, 1, true)
        else
            tt:AddLine(HEX.bad .. "OFF|r: /macro opens the default window. Use /bmacro to open Better Macros.", 1, 1, 1, true)
        end
    end
    ns.RefreshReplaceToggle()

    UI.combatText = ns.Text(f, "GameFontNormalSmall", "In combat: saving disabled")
    UI.combatText:SetTextColor(C.bad[1], C.bad[2], C.bad[3])
    UI.combatText:SetPoint("RIGHT", replace, "LEFT", -12, 0)

    local line = ns.Line(f)
    line:SetPoint("TOPLEFT", 1, -33)
    line:SetPoint("TOPRIGHT", -1, -33)

    local left = CreateFrame("Frame", nil, f)
    left:SetPoint("TOPLEFT", PAD, TOP)
    left:SetPoint("BOTTOMLEFT", PAD, PAD)
    left:SetWidth(LEFT_W)

    local mid = CreateFrame("Frame", nil, f)
    mid:SetPoint("TOPLEFT", MID_X, TOP)
    mid:SetPoint("BOTTOMLEFT", MID_X, PAD)
    mid:SetWidth(MID_W)

    local right = CreateFrame("Frame", nil, f)
    right:SetPoint("TOPLEFT", RIGHT_X, TOP)
    right:SetPoint("BOTTOMLEFT", RIGHT_X, PAD)
    right:SetWidth(RIGHT_W)

    -- Left: macro list ----------------------------------------------------
    local tabW = (LEFT_W - 4) / 2
    UI.tabGeneral = ns.Button(left, "General", tabW, 24)
    UI.tabGeneral:SetPoint("TOPLEFT")
    UI.tabGeneral:SetScript("OnClick", function() ns.SelectTab(false) end)
    ns.AttachTooltip(UI.tabGeneral, "General macros", "Shared by every character on your account.")

    UI.tabChar = ns.Button(left, "Character", tabW, 24)
    UI.tabChar:SetPoint("TOPRIGHT")
    UI.tabChar:SetScript("OnClick", function() ns.SelectTab(true) end)
    ns.AttachTooltip(UI.tabChar, "Character macros", "Only available on this character.")

    UI.list = ns.List(left, 26, CreateMacroRow, UpdateMacroRow)
    UI.list:SetPoint("TOPLEFT", 0, -30)
    UI.list:SetPoint("BOTTOMRIGHT", 0, 32)
    UI.listEmpty = ns.Text(UI.list, "GameFontDisableSmall", "No macros yet.\nClick New to create one.")
    UI.listEmpty:SetPoint("CENTER")
    UI.listEmpty:SetJustifyH("CENTER")

    UI.new = ns.Button(left, "New", tabW, 26)
    UI.new:SetPoint("BOTTOMLEFT")
    UI.new:SetScript("OnClick", NewMacro)

    UI.delete = ns.Button(left, "Delete", tabW, 26)
    UI.delete:SetPoint("BOTTOMRIGHT")
    UI.delete:SetScript("OnClick", function()
        if not state.selected then return end
        local name = GetMacroInfo(state.selected)
        StaticPopup_Show("BETTERMACROS_DELETE", name, nil, state.selected)
    end)

    -- Middle: editor ------------------------------------------------------
    local iconBtn = CreateFrame("Button", nil, mid, "BackdropTemplate")
    iconBtn:SetSize(46, 46)
    iconBtn:SetPoint("TOPLEFT")
    ns.Backdrop(iconBtn, THEME.field)
    UI.iconTex = iconBtn:CreateTexture(nil, "ARTWORK")
    UI.iconTex:SetPoint("TOPLEFT", 3, -3)
    UI.iconTex:SetPoint("BOTTOMRIGHT", -3, 3)
    UI.iconTex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    iconBtn:SetScript("OnClick", function(self)
        ns.IconPicker.Toggle(self, state.icon, function(icon)
            state.icon = icon
            UI.iconTex:SetTexture(type(icon) == "string" and not icon:find("[\\/]") and ("Interface\\Icons\\" .. icon) or icon)
            ns.MarkDirty()
        end)
    end)
    iconBtn:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Macro icon", GOLD[1], GOLD[2], GOLD[3])
        GameTooltip:AddLine("Click to choose. The question mark is the dynamic icon: with #showtooltip it shows whatever the macro would cast.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    iconBtn:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(unpack(THEME.border))
        GameTooltip:Hide()
    end)
    UI.iconBtn = iconBtn

    local nameLabel = ns.Text(mid, "GameFontNormalSmall", "Name")
    nameLabel:SetPoint("TOPLEFT", iconBtn, "TOPRIGHT", 10, 0)
    UI.name = ns.EditBox(mid, 200, 24)
    UI.name:SetPoint("BOTTOMLEFT", iconBtn, "BOTTOMRIGHT", 10, 0)
    UI.name:SetMaxLetters(16)
    UI.name:HookScript("OnTextChanged", function(_, user) if user then ns.MarkDirty() end end)
    UI.name:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        UI.editor:SetFocus()
    end)
    UI.kindText = ns.Text(mid, "GameFontDisableSmall")
    UI.kindText:SetPoint("LEFT", UI.name, "RIGHT", 10, 0)

    local textLabel = ns.Text(mid, "GameFontNormalSmall", "Macro text")
    textLabel:SetPoint("TOPLEFT", 0, -58)
    local hint = ns.Text(mid, "GameFontDisableSmall", "Everything on the right inserts at the cursor")
    hint:SetPoint("TOPRIGHT", 0, -58)
    hint:SetJustifyH("RIGHT")

    local box, eb = ns.ScrollEditor(mid)
    box:SetPoint("TOPLEFT", 0, -74)
    box:SetPoint("TOPRIGHT", 0, -74)
    box:SetHeight(228)
    UI.editorBox, UI.editor = box, eb
    eb:SetMaxLetters(ns.MAX_LEN)
    eb:HookScript("OnTextChanged", function(_, user)
        if user then ns.MarkDirty() end
        ns.UpdateCounter()
    end)
    eb:HookScript("OnMouseDown", function(self) self.touched = true end)
    eb:HookScript("OnEditFocusGained", function(self) self.touched = true end)

    UI.emptyText = ns.Text(box, "GameFontDisable", "Select a macro on the left, or click New.")
    UI.emptyText:SetPoint("CENTER")

    UI.counter = ns.Text(mid, "GameFontHighlightSmall")
    UI.counter:SetPoint("TOPRIGHT", box, "BOTTOMRIGHT", 0, -4)
    UI.counter:SetJustifyH("RIGHT")
    UI.dirtyText = ns.Text(mid, "GameFontNormalSmall", "Unsaved changes")
    UI.dirtyText:SetTextColor(C.warn[1], C.warn[2], C.warn[3])
    UI.dirtyText:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -4)
    UI.dirtyText:Hide()

    local gear = ns.Gear.Build(mid, MID_W)
    gear:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -26)

    UI.save = ns.Button(mid, "Save", 110, 26)
    UI.save:SetPoint("BOTTOMLEFT")
    UI.save:SetScript("OnClick", function() ns.SaveCurrent() end)
    ns.AttachTooltip(UI.save, "Save", "Also happens automatically when you pick another macro or close the window.")

    UI.revert = ns.Button(mid, "Revert", 90, 26)
    UI.revert:SetPoint("LEFT", UI.save, "RIGHT", 6, 0)
    UI.revert:SetScript("OnClick", function() LoadSelected() end)
    ns.AttachTooltip(UI.revert, "Revert", "Throws away unsaved changes.")

    local dragHint = ns.Text(mid, "GameFontDisableSmall", "Drag macros from the list onto your bars")
    dragHint:SetPoint("BOTTOMRIGHT", 0, 8)
    dragHint:SetJustifyH("RIGHT")

    -- Right: search + builder / commands ----------------------------------
    UI.search = ns.EditBox(right, RIGHT_W, 24)
    UI.search:SetPoint("TOPLEFT")
    ns.Placeholder(UI.search, "Search your spells, items & mounts...")

    local tw = (RIGHT_W - 4) / 2
    UI.tabBuilder = ns.Button(right, "Builder", tw, 22)
    UI.tabBuilder:SetPoint("TOPLEFT", 0, -30)
    UI.tabBuilder:SetScript("OnClick", function() ns.SelectRightTab("builder") end)
    ns.AttachTooltip(UI.tabBuilder, "Conditional builder", "Click targets and conditions to build [@unit,conditions] blocks with a live preview.")

    UI.tabCommands = ns.Button(right, "Commands", tw, 22)
    UI.tabCommands:SetPoint("TOPRIGHT", 0, -30)
    UI.tabCommands:SetScript("OnClick", function() ns.SelectRightTab("commands") end)
    ns.AttachTooltip(UI.tabCommands, "Command palette", "Every common slash command and directive, with explanations and examples.")

    local content = CreateFrame("Frame", nil, right)
    content:SetPoint("TOPLEFT", 0, -60)
    content:SetPoint("BOTTOMRIGHT")
    UI.builder = ns.Builder.Build(content, RIGHT_W)
    UI.builder:SetAllPoints()
    UI.commands = ns.Commands.Build(content, RIGHT_W)
    UI.commands:SetAllPoints()

    ns.Search.Attach(UI.search, right)
    ns.SelectRightTab(ns.db.rightTab)

    -- Show / hide -----------------------------------------------------------
    f:SetScript("OnShow", function()
        RefreshList()
        if not state.selected then
            local list = ns.GetMacros(state.perChar)
            state.selected = list[1] and list[1].index or nil
        end
        if not state.dirty then LoadSelected() end
        RefreshList()
        ScrollToSelected()
        ns.Gear.Refresh()
    end)
    f:SetScript("OnHide", function()
        ns.SaveCurrent()
        UI.editor:ClearFocus()
        UI.name:ClearFocus()
        ns.IconPicker.Hide()
        ns.Search.Clear()
        ns.HideCopy()
    end)
end

function ns.Show()
    if not ns.db then return end
    if not UI.frame then Build() end
    UI.frame:Show()
end

function ns.ToggleUI()
    if UI.frame and UI.frame:IsShown() then
        UI.frame:Hide()
    else
        ns.Show()
    end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
ns.On("UPDATE_MACROS", function()
    if UI.frame and UI.frame:IsShown() then
        if state.selected and not GetMacroInfo(state.selected) then
            state.selected = nil
            LoadSelected()
        end
        RefreshList()
    end
end)
ns.On("PLAYER_REGEN_DISABLED", function() UpdateButtons() end)
ns.On("PLAYER_REGEN_ENABLED", function() UpdateButtons() end)
