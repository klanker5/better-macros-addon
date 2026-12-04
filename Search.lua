local _, ns = ...
local THEME, HEX = ns.THEME, ns.HEX
local GOLD = THEME.gold

local Search = {}
ns.Search = Search

local MAX_RESULTS = 150
local KIND_ORDER = { spell = 1, item = 2, mount = 3 }
local index, dirty = {}, true
local overlay, list, info, box

---------------------------------------------------------------------------
-- Index
---------------------------------------------------------------------------
local function Add(seen, e)
    if not e.name or e.name == "" then return end
    local key = e.kind .. ":" .. tostring(e.id or e.name)
    if seen[key] then return end
    seen[key] = true
    e.lower = e.name:lower()
    index[#index + 1] = e
end

local function IndexSpells(seen)
    if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and Enum.SpellBookSpellBank) then return end
    local bank = Enum.SpellBookSpellBank.Player
    local T = Enum.SpellBookItemType
    for i = 1, C_SpellBook.GetNumSpellBookSkillLines() do
        local line = C_SpellBook.GetSpellBookSkillLineInfo(i)
        if line and not line.shouldHide then
            for slot = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
                local s = C_SpellBook.GetSpellBookItemInfo(slot, bank)
                if s and s.itemType == T.Spell and not s.isPassive then
                    Add(seen, {
                        kind = "spell", id = s.spellID, name = s.name, icon = s.iconID,
                        sub = s.isOffSpec and "Spell, other spec" or (line.name or "Spell"),
                    })
                elseif s and s.itemType == T.Flyout and GetFlyoutInfo then
                    local _, _, numSlots, known = GetFlyoutInfo(s.actionID)
                    if known and numSlots then
                        for f = 1, numSlots do
                            local spellID, overrideID, isKnown, spellName = GetFlyoutSlotInfo(s.actionID, f)
                            if isKnown and spellName then
                                Add(seen, {
                                    kind = "spell", id = spellID, name = spellName,
                                    icon = C_Spell.GetSpellTexture(overrideID or spellID),
                                    sub = s.name or "Flyout",
                                })
                            end
                        end
                    end
                end
            end
        end
    end

    local numPet = C_SpellBook.HasPetSpells and C_SpellBook.HasPetSpells()
    if numPet and numPet > 0 then
        for slot = 1, numPet do
            local s = C_SpellBook.GetSpellBookItemInfo(slot, Enum.SpellBookSpellBank.Pet)
            if s and s.itemType == T.Spell and not s.isPassive then
                Add(seen, { kind = "spell", id = s.spellID, name = s.name, icon = s.iconID, sub = "Pet ability" })
            end
        end
    end
end

local function ItemName(itemID)
    return (C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID))
        or (C_Item.GetItemInfo and C_Item.GetItemInfo(itemID))
end

local function IndexItems(seen)
    for slot = 1, 19 do
        local id = GetInventoryItemID("player", slot)
        if id then
            local usable = C_Item.GetItemSpell(id) ~= nil
            Add(seen, {
                kind = "item", id = id, name = ItemName(id), icon = GetInventoryItemTexture("player", slot),
                usable = usable, sub = usable and ("Equipped, slot " .. slot) or "Equipped",
            })
        end
    end
    local lastBag = NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5
    for bag = 0, lastBag do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local c = C_Container.GetContainerItemInfo(bag, slot)
            if c and c.itemID then
                local usable = C_Item.GetItemSpell(c.itemID) ~= nil
                Add(seen, {
                    kind = "item", id = c.itemID, name = c.itemName or ItemName(c.itemID), icon = c.iconFileID,
                    usable = usable, sub = usable and "Item, use" or "Item",
                })
            end
        end
    end
end

local function IndexMounts(seen)
    if not (C_MountJournal and C_MountJournal.GetMountIDs) then return end
    for _, mountID in ipairs(C_MountJournal.GetMountIDs()) do
        local name, spellID, icon, _, _, _, _, _, _, shouldHide, isCollected = C_MountJournal.GetMountInfoByID(mountID)
        if name and isCollected and not shouldHide then
            Add(seen, { kind = "mount", id = spellID, name = name, icon = icon, sub = "Mount" })
        end
    end
end

local function Rebuild()
    wipe(index)
    local seen = {}
    IndexSpells(seen)
    IndexItems(seen)
    IndexMounts(seen)
    dirty = false
end

local function MarkDirty()
    dirty = true
    if overlay and overlay:IsShown() and box then
        Search.Update(box:GetText())
    end
end
ns.On("SPELLS_CHANGED", MarkDirty)
ns.On("BAG_UPDATE_DELAYED", MarkDirty)
ns.On("PLAYER_EQUIPMENT_CHANGED", MarkDirty)
ns.On("NEW_MOUNT_ADDED", MarkDirty)

function Search.Query(q)
    if dirty then Rebuild() end
    q = strtrim((q or ""):lower())
    local res = {}
    if q == "" then return res end
    for _, e in ipairs(index) do
        local s = e.lower:find(q, 1, true)
        if s then
            if e.lower == q then
                e.score = 0
            elseif s == 1 then
                e.score = 1
            elseif e.lower:sub(s - 1, s - 1) == " " then
                e.score = 2
            else
                e.score = 3
            end
            res[#res + 1] = e
        end
    end
    table.sort(res, function(a, b)
        if a.score ~= b.score then return a.score < b.score end
        if a.kind ~= b.kind then return KIND_ORDER[a.kind] < KIND_ORDER[b.kind] end
        return a.lower < b.lower
    end)
    for i = #res, MAX_RESULTS + 1, -1 do res[i] = nil end
    return res
end

---------------------------------------------------------------------------
-- Results overlay
---------------------------------------------------------------------------
local function Activate(e, nameOnly)
    ns.InsertName(e.name, (e.kind == "item") and "item" or "spell", nameOnly)
end

local function PaintRow(row)
    if row.hover then
        row:SetBackdropColor(1, 1, 1, 0.06)
        row:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.6)
    else
        row:SetBackdropColor(0, 0, 0, 0)
        row:SetBackdropBorderColor(0, 0, 0, 0)
    end
end

local function CreateRow(lst)
    local row = CreateFrame("Button", nil, lst, "BackdropTemplate")
    ns.Backdrop(row, { 0, 0, 0, 0 }, { 0, 0, 0, 0 })
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(22, 22)
    row.icon:SetPoint("LEFT", 3, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.sub = ns.Text(row, "GameFontDisableSmall")
    row.sub:SetPoint("RIGHT", -4, 0)
    row.sub:SetJustifyH("RIGHT")
    row.sub:SetWidth(110)
    row.sub:SetWordWrap(false)
    row.name = ns.Text(row, "GameFontHighlight")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.name:SetPoint("RIGHT", row.sub, "LEFT", -4, 0)
    row.name:SetWordWrap(false)

    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", function(self, button)
        Activate(self.data, IsShiftKeyDown() or button == "RightButton")
    end)
    row:SetScript("OnEnter", function(self)
        self.hover = true
        PaintRow(self)
        local e = self.data
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        if e.kind == "item" then
            GameTooltip:SetItemByID(e.id)
        elseif e.id then
            GameTooltip:SetSpellByID(e.id)
        else
            GameTooltip:SetText(e.name)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("|cff8cff8cClick:|r insert (" .. ((e.kind == "item") and "/use" or "/cast") .. " on an empty line)", 1, 1, 1)
        GameTooltip:AddLine("|cff8cff8cShift/right-click:|r insert the name only", 1, 1, 1)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function(self)
        self.hover = false
        PaintRow(self)
        GameTooltip:Hide()
    end)
    return row
end

local function UpdateRow(row, e)
    row.icon:SetTexture(e.icon or 134400)
    row.name:SetText(e.name)
    if e.kind == "item" and not e.usable then
        row.name:SetTextColor(0.8, 0.8, 0.8)
    else
        row.name:SetTextColor(1, 1, 1)
    end
    row.sub:SetText(e.sub or "")
    PaintRow(row)
end

function Search.Update(text)
    if not overlay then return end
    text = strtrim(text or "")
    if text == "" then
        overlay:Hide()
        return
    end
    local res = Search.Query(text)
    list:SetData(res)
    if #res == 0 then
        info:SetText(HEX.muted .. "No spells, items or mounts match.|r")
    else
        info:SetText(("%s%d result%s|r   %sEnter inserts the first one, Esc closes|r")
            :format(HEX.gold, #res, #res == 1 and "" or "s", HEX.muted))
    end
    overlay:Show()
end

function Search.Attach(searchBox, parent)
    box = searchBox
    overlay = ns.Panel(parent, THEME.bg)
    overlay:SetPoint("TOPLEFT", searchBox, "BOTTOMLEFT", 0, -4)
    overlay:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
    overlay:SetFrameLevel(parent:GetFrameLevel() + 40)
    overlay:EnableMouse(true)
    overlay:Hide()

    info = ns.Text(overlay, "GameFontHighlightSmall")
    info:SetPoint("TOPLEFT", 6, -6)

    list = ns.List(overlay, 28, CreateRow, UpdateRow)
    list:SetPoint("TOPLEFT", 4, -22)
    list:SetPoint("BOTTOMRIGHT", -4, 4)

    searchBox:HookScript("OnTextChanged", function(self) Search.Update(self:GetText()) end)
    searchBox:SetScript("OnEnterPressed", function(self)
        local first = list.data[1]
        self:ClearFocus()
        if first and overlay:IsShown() then Activate(first, false) end
    end)
    searchBox:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        self:ClearFocus()
    end)
    -- clicking back into the box brings the results back
    searchBox:HookScript("OnEditFocusGained", function(self) Search.Update(self:GetText()) end)
end

-- Click anywhere outside the results (and the box) closes them; the query is kept.
ns.On("GLOBAL_MOUSE_DOWN", function()
    if not (overlay and overlay:IsShown()) then return end
    if overlay:IsMouseOver() or (box and box:IsMouseOver()) then return end
    overlay:Hide()
    if box then box:ClearFocus() end
end)

function Search.Clear()
    if box then box:SetText("") end
end
