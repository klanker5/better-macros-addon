# Better Macros

A replacement for the Blizzard macro window that makes writing macros easier.

## Install
Copy the `BetterMacros` folder to `World of Warcraft/_retail_/Interface/AddOns/` and `/reload`.
If the addon shows as "out of date", check your client's number with
`/dump select(4, GetBuildInfo())` and put it on the `## Interface:` line of `BetterMacros.toc`.

## Opening it
- `/macro`, or Macros in the game menu (when "Replace Blizzard UI" is on)
- `/bmacro` or `/bettermacros`
- The addon compartment button by the minimap, or a keybind (Key Bindings > AddOns)

## Features
- **Macro list**: General and Character tabs with slot counts, New and Delete, drag rows onto action bars.
- **Editor**: icon picker (or take the icon of any spell or item), 16-character name, 255-character counter, autosave when you switch macros or close, Revert.
- **Conditional builder**: click an @target (gold = selected) and conditions. Each condition cycles off, green yes `[help]`, red no `[nohelp]`. Chips with a value box (`spec:2`, `form:1`, `known:...`) are included. Add several clauses plus a `[]` fallback, check the live preview, then Insert.
- **Command palette**: every common slash command, directive and `reset=` option, with a tooltip and an example.
- **On-use gear**: equipped items with a Use effect. Click to insert `/use 13`, Shift-click to insert the item name.
- **Search**: your spellbook (flyouts and pet spells included), bags, equipped gear and collected mounts. Click to insert, Shift-click for the name only, Enter for the first result.

Inserting is context aware: on an empty line you get `/cast Name` (or `/use` for items). After a command or a `]` you get just the name. In a `/castsequence` you get `, Name`, and after an existing spell you get `; Name`.

## Slash commands
| Command | Effect |
|---|---|
| `/bmacro` | Toggle the window |
| `/bmacro blizz` | Open the default Blizzard window once |
| `/bmacro replace` | Toggle replacing the Blizzard window |
| `/bmacro reset` | Reset window position |

## Files
| File | Purpose |
|---|---|
| Theme.lua | Colour palette |
| Keywords.lua | Every target, condition and command, with tooltip text. Edit this file to add more. |
| Widgets.lua | Themed buttons, toggles, edit boxes, lists |
| Core.lua | Saved settings, events, macro API helpers, Blizzard hook, slash commands |
| Insert.lua | Context-aware insertion into the editor |
| MainFrame.lua | Main window |
| Builder.lua / Commands.lua | Right-hand tabs |
| Gear.lua / Search.lua / IconPicker.lua | Gear strip, search, icon picker |
