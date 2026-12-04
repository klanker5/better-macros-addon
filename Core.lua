local ADDON, ns = ...

ns.ADDON = ADDON
ns.VERSION = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "1.0.0"
ns.DYNAMIC_ICON = 134400 -- INV_Misc_QuestionMark: lets #showtooltip pick the icon
ns.MAX_LEN = 255
ns.ICON = "Interface\\AddOns\\" .. ADDON .. "\\icon"

local DEFAULTS = {
    replaceBlizzard = true,
    rightTab = "builder",
    point = nil,
}

function ns.Print(...)
    print("|cffffd100Better Macros|r:", ...)
end

-- These globals live in Blizzard_MacroUI (load on demand), so fall back to known values.
function ns.AccountMax() return MAX_ACCOUNT_MACROS or 120 end
function ns.CharMax() return MAX_CHARACTER_MACROS or 30 end

---------------------------------------------------------------------------
-- Event dispatch
---------------------------------------------------------------------------
local handlers = {}
local eventFrame = CreateFrame("Frame")
eventFrame:SetScript("OnEvent", function(_, event, ...)
    for _, fn in ipairs(handlers[event]) do fn(...) end
end)

function ns.On(event, fn)
    if not handlers[event] then
        handlers[event] = {}
        eventFrame:RegisterEvent(event)
    end
    table.insert(handlers[event], fn)
end

---------------------------------------------------------------------------
-- Macro data
---------------------------------------------------------------------------
function ns.GetMacros(perChar)
    local numAcc, numChar = GetNumMacros()
    local start, count = 0, numAcc
    if perChar then start, count = ns.AccountMax(), numChar end
    local list = {}
    for i = 1, count do
        local index = start + i
        local name, icon, body = GetMacroInfo(index)
        if name then
            list[#list + 1] = { index = index, name = name, icon = icon, body = body }
        end
    end
    return list, numAcc, numChar
end

function ns.IsCharMacro(index)
    return index and index > ns.AccountMax()
end

-- Saving can re-sort macros, so look a macro up again by its content.
function ns.FindMacro(name, body, perChar)
    for _, m in ipairs((ns.GetMacros(perChar))) do
        if m.name == name and m.body == body then return m.index end
    end
end

---------------------------------------------------------------------------
-- Replacing the Blizzard window
---------------------------------------------------------------------------
function ns.HookBlizzard()
    if ns.blizzHooked or not MacroFrame then return end
    ns.blizzHooked = true

    MacroFrame:HookScript("OnShow", function(self)
        if ns.db and ns.db.replaceBlizzard and not ns.bypassBlizzard then
            self:SetAlpha(0) -- avoid a one-frame flash of the old window
            C_Timer.After(0, function()
                HideUIPanel(self)
                self:SetAlpha(1)
                ns.Show()
            end)
        end
    end)
    MacroFrame:HookScript("OnHide", function()
        ns.bypassBlizzard = false
    end)
end

function ns.OpenBlizzard()
    if ns.UI and ns.UI.frame and ns.UI.frame:IsShown() then ns.UI.frame:Hide() end
    ns.bypassBlizzard = true
    if ShowMacroFrame then
        ShowMacroFrame()
    else
        C_AddOns.LoadAddOn("Blizzard_MacroUI")
        if MacroFrame then ShowUIPanel(MacroFrame) end
    end
end

---------------------------------------------------------------------------
-- Init
---------------------------------------------------------------------------
ns.On("ADDON_LOADED", function(name)
    if name == ADDON then
        BetterMacrosDB = BetterMacrosDB or {}
        for k, v in pairs(DEFAULTS) do
            if BetterMacrosDB[k] == nil then BetterMacrosDB[k] = v end
        end
        ns.db = BetterMacrosDB
    elseif name == "Blizzard_MacroUI" then
        ns.HookBlizzard()
    end
end)

ns.On("PLAYER_LOGIN", function()
    if MacroFrame then ns.HookBlizzard() end
end)

---------------------------------------------------------------------------
-- Slash commands, keybinding, addon compartment
---------------------------------------------------------------------------
SLASH_BETTERMACROS1 = "/bmacro"
SLASH_BETTERMACROS2 = "/bettermacros"
SlashCmdList.BETTERMACROS = function(msg)
    msg = strtrim((msg or ""):lower())
    if msg == "blizz" or msg == "blizzard" then
        ns.OpenBlizzard()
    elseif msg == "replace" then
        ns.db.replaceBlizzard = not ns.db.replaceBlizzard
        ns.Print("Replace Blizzard macro window: " .. (ns.db.replaceBlizzard and "|cff8cff8cON|r" or "|cffff7070OFF|r"))
        if ns.RefreshReplaceToggle then ns.RefreshReplaceToggle() end
    elseif msg == "reset" then
        ns.db.point = nil
        if ns.UI and ns.UI.frame then
            ns.UI.frame:ClearAllPoints()
            ns.UI.frame:SetPoint("CENTER")
        end
        ns.Print("Window position reset.")
    elseif msg == "help" then
        ns.Print("/bmacro - toggle window")
        ns.Print("/bmacro blizz - open the default Blizzard macro window")
        ns.Print("/bmacro replace - toggle replacing the Blizzard window")
        ns.Print("/bmacro reset - reset window position")
    else
        ns.ToggleUI()
    end
end

BINDING_HEADER_BETTERMACROS = "Better Macros"
BINDING_NAME_BETTERMACROS_TOGGLE = "Toggle Better Macros"

function BetterMacros_Toggle() ns.ToggleUI() end
function BetterMacros_OnAddonCompartmentClick() ns.ToggleUI() end
