local _, ns = ...

-- Smart insertion into the macro editor.
-- Each helper looks at the text before the cursor on the current line and
-- decides whether to start a new command, append to one, or add an alternative.

local function GetEditor()
    local eb = ns.UI and ns.UI.editor
    if not eb or not (ns.state and ns.state.selected) then
        ns.Print("Select or create a macro first.")
        return nil
    end
    -- if the user never clicked in the editor, append at the end rather than at 0
    if not eb.touched then eb:SetCursorPosition(#(eb:GetText() or "")) end
    eb.touched = true
    eb:SetFocus()
    return eb
end

local function LineBeforeCursor(eb)
    local text = eb:GetText() or ""
    local pos = eb:GetCursorPosition() or #text
    return text:sub(1, pos):match("[^\n]*$") or ""
end

local function Room(eb)
    return ns.MAX_LEN - (eb:GetNumLetters() or 0)
end

local function NoRoom(need, room)
    ns.Print(("Not enough room: that needs %d characters but only %d are left (macros are capped at %d).")
        :format(need, math.max(room, 0), ns.MAX_LEN))
    if ns.FlashCounter then ns.FlashCounter() end
end

local function Put(eb, str)
    local need, room = strlenutf8(str), Room(eb)
    if need > room then
        NoRoom(need, room)
        return false
    end
    eb:Insert(str)
    ns.MarkDirty()
    return true
end

local function IsBlank(s)       return s:match("^%s*$") ~= nil end
local function IsBareCommand(s) return s:match("^%s*[/#]%S+$") ~= nil end      -- "/cast" or "#showtooltip"
local function EndsWithSep(s)   return s:match("[%s%],;=]$") ~= nil end

local LIST_COMMANDS = { "^%s*/castsequence", "^%s*/castrandom", "^%s*/userandom" }
local function IsListCommand(s)
    s = s:lower()
    for _, p in ipairs(LIST_COMMANDS) do
        if s:match(p) then return true end
    end
    return false
end

-- Spell / item / mount name.
--   nameOnly = just drop the name at the cursor
function ns.InsertName(name, kind, nameOnly)
    local eb = GetEditor()
    if not eb then return end
    local line = LineBeforeCursor(eb)
    local str
    if nameOnly then
        str = (IsBlank(line) or EndsWithSep(line)) and name or (" " .. name)
    elseif IsBlank(line) then
        str = ((kind == "item") and "/use " or "/cast ") .. name
    elseif IsBareCommand(line) then
        str = " " .. name
    elseif EndsWithSep(line) then
        str = name
    elseif IsListCommand(line) then
        str = ", " .. name
    else
        str = "; " .. name
    end
    Put(eb, str)
end

-- Equipment slot (e.g. /use 13)
function ns.InsertSlot(slot)
    local eb = GetEditor()
    if not eb then return end
    local line = LineBeforeCursor(eb)
    local str
    if IsBlank(line) then
        str = "/use " .. slot
    elseif line:lower():match("^%s*/use%s*$") then
        str = (line:match("%s$") and "" or " ") .. slot
    elseif EndsWithSep(line) and line:lower():match("^%s*/use") then
        str = tostring(slot)
    else
        str = "\n/use " .. slot
    end
    Put(eb, str)
end

-- Conditional block(s) like [@mouseover,help,nodead][]
function ns.InsertConditional(cond)
    local eb = GetEditor()
    if not eb then return end
    local line = LineBeforeCursor(eb)
    local str
    if IsBlank(line) then
        str = "/cast " .. cond .. " "
    elseif IsBareCommand(line) then
        str = " " .. cond .. " "
    elseif line:match("[%s%];]$") then
        str = cond .. " "
    else
        str = "; " .. cond .. " "
    end
    Put(eb, str)
end

-- Entries from ns.COMMAND_GROUPS
function ns.InsertCommand(entry)
    local eb = GetEditor()
    if not eb then return end

    if entry.kind == "directive" then
        local text = eb:GetText() or ""
        local first = text:match("^[^\n]*")
        local newText
        if first:match("^#show") then
            if first == entry.insert then
                ns.Print(entry.insert .. " is already the first line.")
                return
            end
            newText = entry.insert .. text:sub(#first + 1)
        elseif text == "" then
            newText = entry.insert .. "\n"
        else
            newText = entry.insert .. "\n" .. text
        end
        local need = strlenutf8(newText)
        if need > ns.MAX_LEN then
            NoRoom(need - strlenutf8(text), ns.MAX_LEN - strlenutf8(text))
            return
        end
        eb:SetText(newText)
        eb:SetCursorPosition(#newText)
        ns.MarkDirty()
        return
    end

    local line = LineBeforeCursor(eb)
    if entry.kind == "inline" then
        local lead = (IsBlank(line) or line:match("%s$")) and "" or " "
        Put(eb, lead .. entry.insert .. " ")
    else
        Put(eb, (IsBlank(line) and "" or "\n") .. entry.insert)
    end
end
