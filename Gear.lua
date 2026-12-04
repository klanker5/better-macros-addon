local _, ns = ...
local THEME = ns.THEME
local GOLD = THEME.gold

-- Quick-insert panel under the editor:
--   On-use gear / Consumables (bags) / Offensive cooldowns / Defensive cooldowns
local Gear = {}
ns.Gear = Gear

local SLOT_NAMES = {
    [1] = "Head", [2] = "Neck", [3] = "Shoulder", [4] = "Shirt", [5] = "Chest",
    [6] = "Waist", [7] = "Legs", [8] = "Feet", [9] = "Wrist", [10] = "Hands",
    [11] = "Ring 1", [12] = "Ring 2", [13] = "Trinket 1", [14] = "Trinket 2",
    [15] = "Back", [16] = "Main Hand", [17] = "Off Hand", [19] = "Tabard",
}

local BTN, STEP, HEADER_H, GAP = 32, 36, 16, 8
local MAX_ROWS = 2

-- Consumable subclasses, most wanted first (Enum.ItemConsumableSubclass)
local CONSUMABLE_ORDER = { [1] = 1, [5] = 2, [3] = 3, [2] = 4, [7] = 5, [8] = 6, [0] = 7 }

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function ItemName(itemID)
    return (C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID))
        or (C_Item.GetItemInfo and C_Item.GetItemInfo(itemID))
end

local function Clean(v)
    if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
    return v
end

local function IsKnown(spellID)
    if C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(spellID) then return true end
    if IsPlayerSpell and IsPlayerSpell(spellID) then return true end
    return false
end

---------------------------------------------------------------------------
-- Icon row section
---------------------------------------------------------------------------
local container
local sections = {}

local function OnEnter(self)
    self:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 1)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    self.section.tooltip(self.entry)
    GameTooltip:Show()
end

local function OnLeave(self)
    self:SetBackdropBorderColor(unpack(THEME.border))
    GameTooltip:Hide()
end

local function OnClick(self, button)
    self.section.click(self.entry, IsShiftKeyDown() or button == "RightButton")
end

local function CreateIcon(sec, i)
    local b = CreateFrame("Button", nil, sec, "BackdropTemplate")
    b:SetSize(BTN, BTN)
    ns.Backdrop(b, THEME.field)
    b.tex = b:CreateTexture(nil, "ARTWORK")
    b.tex:SetPoint("TOPLEFT", 2, -2)
    b.tex:SetPoint("BOTTOMRIGHT", -2, 2)
    b.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.corner = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    b.corner:SetPoint("BOTTOMRIGHT", -2, 2)
    b.section = sec
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", OnClick)
    b:SetScript("OnEnter", OnEnter)
    b:SetScript("OnLeave", OnLeave)
    sec.buttons[i] = b
    return b
end

local function SetEntries(sec, entries)
    local perRow = math.max(1, math.floor((sec:GetWidth() + (STEP - BTN)) / STEP))
    local n = math.min(#entries, perRow * MAX_ROWS)
    for i = 1, n do
        local e = entries[i]
        local b = sec.buttons[i] or CreateIcon(sec, i)
        local col, row = (i - 1) % perRow, math.floor((i - 1) / perRow)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", col * STEP, -HEADER_H - row * STEP)
        b.entry = e
        b.tex:SetTexture(e.icon)
        b.corner:SetText(e.corner or "")
        b:Show()
    end
    for i = n + 1, #sec.buttons do sec.buttons[i]:Hide() end
    sec.empty:SetShown(n == 0)
    local rows = (n == 0) and 0 or math.ceil(n / perRow)
    sec:SetHeight(HEADER_H + ((rows == 0) and 16 or (rows * STEP - (STEP - BTN))) + GAP)
end

local function Section(title, emptyText, anchor, width)
    local sec = CreateFrame("Frame", nil, container)
    sec:SetWidth(width)
    if anchor then
        sec:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, 0)
    else
        sec:SetPoint("TOPLEFT")
    end
    sec.buttons = {}
    local header = ns.Text(sec, "GameFontNormalSmall", title)
    header:SetPoint("TOPLEFT")
    sec.empty = ns.Text(sec, "GameFontDisableSmall", emptyText)
    sec.empty:SetPoint("TOPLEFT", 0, -HEADER_H)
    sec:SetHeight(HEADER_H + 16 + GAP)
    sections[#sections + 1] = sec
    return sec
end

---------------------------------------------------------------------------
-- Click / tooltip behaviour per section
---------------------------------------------------------------------------
local function GearTooltip(e)
    GameTooltip:SetInventoryItem("player", e.slot)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(("|cff8cff8cClick:|r insert /use %d  (%s)"):format(e.slot, SLOT_NAMES[e.slot] or "slot"), 1, 1, 1)
    GameTooltip:AddLine("|cff8cff8cShift/right-click:|r insert the item name", 1, 1, 1)
    GameTooltip:AddLine("Slot numbers keep working when you swap trinkets.", 0.62, 0.58, 0.52, true)
end

local function GearClick(e, nameMode)
    if nameMode then
        local name = ItemName(e.itemID)
        if name then ns.InsertName(name, "item") end
    else
        ns.InsertSlot(e.slot)
    end
end

local function ItemTooltip(e)
    GameTooltip:SetItemByID(e.itemID)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("|cff8cff8cClick:|r insert /use " .. (e.name or "item"), 1, 1, 1)
    GameTooltip:AddLine("|cff8cff8cShift/right-click:|r insert the name only", 1, 1, 1)
end

local function ItemClick(e, nameOnly)
    local name = e.name or ItemName(e.itemID)
    if name then ns.InsertName(name, "item", nameOnly) end
end

local function SpellTooltip(e)
    GameTooltip:SetSpellByID(e.shownID)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("|cff8cff8cClick:|r insert /cast " .. e.name, 1, 1, 1)
    GameTooltip:AddLine("|cff8cff8cShift/right-click:|r insert the name only", 1, 1, 1)
end

local function SpellClick(e, nameOnly)
    ns.InsertName(e.name, "spell", nameOnly)
end

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------
local function GearEntries()
    local list = {}
    for slot = 1, 19 do
        local itemID = GetInventoryItemID("player", slot)
        if itemID and C_Item.GetItemSpell(itemID) then
            list[#list + 1] = {
                slot = slot, itemID = itemID, corner = slot,
                icon = GetInventoryItemTexture("player", slot),
            }
        end
    end
    return list
end

local function BagEntries()
    local list, seen = {}, {}
    local lastBag = NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5
    for bag = 0, lastBag do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local c = C_Container.GetContainerItemInfo(bag, slot)
            local id = c and c.itemID
            if id and not seen[id] then
                seen[id] = true
                local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(id)
                if classID == Enum.ItemClass.Consumable and C_Item.GetItemSpell(id) then
                    local count = C_Item.GetItemCount(id, false, true) or c.stackCount or 1
                    list[#list + 1] = {
                        itemID = id, icon = c.iconFileID,
                        name = c.itemName or ItemName(id),
                        corner = (count > 1) and count or nil,
                        order = CONSUMABLE_ORDER[subclassID] or 9,
                    }
                end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.order ~= b.order then return a.order < b.order end
        return (a.name or "") < (b.name or "")
    end)
    return list
end

-- Cooldown Manager (Blizzard_CooldownViewer).
-- Primary source: the live viewer frames, which follow the player's own
-- arrangement (spells moved between Essential/Utility, hidden ones, order).
-- Fallback: the static category API, for when the viewer is turned off.
local VIEWERS = { essential = "EssentialCooldownViewer", utility = "UtilityCooldownViewer" }

local function SpellFromCooldownID(cdID)
    local CV = C_CooldownViewer
    local info = CV and CV.GetCooldownViewerCooldownInfo and CV.GetCooldownViewerCooldownInfo(cdID)
    if not info then return nil end
    local ovr, base = Clean(info.overrideSpellID), Clean(info.spellID)
    -- CDM can report a stale override after the talent providing it is gone
    if ovr and ovr > 0 and IsKnown(ovr) then return ovr end
    if base and base > 0 then return base end
    return nil
end

local function ViewerCooldownIDs(key)
    local viewer = _G[VIEWERS[key]]
    local pool = viewer and viewer.itemFramePool
    if not (pool and pool.EnumerateActive) then return nil end
    local items = {}
    for frame in pool:EnumerateActive() do
        local cdID = Clean(frame.cooldownID)
        if type(cdID) == "number" then
            items[#items + 1] = { cdID = cdID, order = Clean(frame.layoutIndex) or 0 }
        end
    end
    if #items == 0 then return nil end
    table.sort(items, function(a, b) return a.order < b.order end)
    local ids = {}
    for i, it in ipairs(items) do ids[i] = it.cdID end
    return ids
end

local function CategoryCooldownIDs(key)
    local CV, cats = C_CooldownViewer, Enum.CooldownViewerCategory
    if not (CV and CV.GetCooldownViewerCategorySet and cats) then return nil end
    local cat = (key == "essential") and cats.Essential or cats.Utility
    if cat == nil then return nil end
    local ok, ids = pcall(CV.GetCooldownViewerCategorySet, cat, false)
    return ok and ids or nil
end

local function CooldownEntries(key, seen)
    local list = {}
    local ids = ViewerCooldownIDs(key) or CategoryCooldownIDs(key) or {}
    for _, cdID in ipairs(ids) do
        local sid = SpellFromCooldownID(cdID)
        local name = sid and not seen[sid] and C_Spell.GetSpellName(sid)
        if name then
            seen[sid] = true
            list[#list + 1] = { spellID = sid, shownID = sid, name = name, icon = C_Spell.GetSpellTexture(sid) }
        end
    end
    return list
end

---------------------------------------------------------------------------
-- Build / refresh
---------------------------------------------------------------------------
local gearSec, bagSec, essSec, utilSec

function Gear.Build(parent, width)
    container = CreateFrame("Frame", nil, parent)
    container:SetWidth(width)

    essSec = Section("Essential cooldowns",
        "Nothing in the Cooldown Manager's Essential bar.", nil, width)
    essSec.tooltip, essSec.click = SpellTooltip, SpellClick

    gearSec = Section("On-use gear",
        "No equipped items with a Use effect.", essSec, width)
    gearSec.tooltip, gearSec.click = GearTooltip, GearClick

    utilSec = Section("Utility cooldowns",
        "Nothing in the Cooldown Manager's Utility bar.", gearSec, width)
    utilSec.tooltip, utilSec.click = SpellTooltip, SpellClick

    bagSec = Section("Consumables",
        "No usable consumables in your bags.", utilSec, width)
    bagSec.tooltip, bagSec.click = ItemTooltip, ItemClick

    container:SetHeight(1)
    return container
end

local function Layout()
    local h = 0
    for _, sec in ipairs(sections) do h = h + sec:GetHeight() end
    container:SetHeight(h)
end

function Gear.RefreshItems()
    if not container then return end
    SetEntries(gearSec, GearEntries())
    SetEntries(bagSec, BagEntries())
    Layout()
end

function Gear.RefreshSpells()
    if not container then return end
    local seen = {}
    SetEntries(essSec, CooldownEntries("essential", seen))
    SetEntries(utilSec, CooldownEntries("utility", seen))
    Layout()
end

function Gear.Refresh()
    Gear.RefreshItems()
    Gear.RefreshSpells()
end

local function Queue(fn, delay)
    local pending
    return function()
        if pending or not (container and container:IsVisible()) then return end
        pending = true
        C_Timer.After(delay, function()
            pending = false
            fn()
        end)
    end
end

-- Spells wait a bit longer: the Cooldown Manager rebuilds its own frames on
-- the same events, and we read those frames.
local queueItems, queueSpells = Queue(Gear.RefreshItems, 0.2), Queue(Gear.RefreshSpells, 0.5)

-- Follow edits made in the Cooldown Manager settings (post-hooks, no taint).
local hooked = {}
local function HookViewers()
    for _, name in pairs(VIEWERS) do
        local v = _G[name]
        if v and not hooked[name] and type(v.RefreshLayout) == "function" then
            hooked[name] = true
            hooksecurefunc(v, "RefreshLayout", queueSpells)
        end
    end
end
ns.On("PLAYER_LOGIN", HookViewers)
ns.On("ADDON_LOADED", HookViewers)
ns.On("PLAYER_EQUIPMENT_CHANGED", queueItems)
ns.On("BAG_UPDATE_DELAYED", queueItems)
ns.On("GET_ITEM_INFO_RECEIVED", queueItems)
ns.On("SPELLS_CHANGED", queueSpells)
ns.On("PLAYER_SPECIALIZATION_CHANGED", queueSpells)
ns.On("TRAIT_CONFIG_UPDATED", queueSpells)
