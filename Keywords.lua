local _, ns = ...

---------------------------------------------------------------------------
-- @unit targets (single-select chips in the builder)
---------------------------------------------------------------------------
ns.TARGETS = {
    { key = "player",          tip = "Yourself. Self-cast heals, shields and buffs without dropping your current target." },
    { key = "target",          tip = "Your current target. This is already the default when no @unit is given, so it is mostly useful inside a fallback clause, e.g. [@mouseover,help][@target]." },
    { key = "focus",           tip = "Your focus target (set with /focus). The classic choice for interrupts, crowd control and tank buffs." },
    { key = "mouseover",       tip = "The unit under your mouse, on unit frames or in the 3D world. Casts on it without changing your target." },
    { key = "cursor",          tip = "Ground-targeted spells (Blizzard, Heroic Leap, traps, world markers...) land instantly at your cursor, skipping the targeting circle." },
    { key = "targettarget",    tip = "Your target's target. Heal whoever the boss is hitting, or attack whatever your friendly target is attacking." },
    { key = "focustarget",     tip = "Your focus's target." },
    { key = "mouseovertarget", tip = "The target of the unit under your mouse." },
    { key = "pet",             tip = "Your pet. Mend Pet, Health Funnel, pet buffs..." },
    { key = "party1",          tip = "Party member 1 (party1 to party4 follow the party frame order). Does not include yourself; use @player for that." },
    { key = "party2",          tip = "Party member 2." },
    { key = "party3",          tip = "Party member 3." },
    { key = "party4",          tip = "Party member 4." },
    { key = "arena1",          tip = "Enemy arena opponent 1 (arena1 to arena3 follow the arena frame order)." },
    { key = "arena2",          tip = "Enemy arena opponent 2." },
    { key = "arena3",          tip = "Enemy arena opponent 3." },
    { key = "none",            tip = "No unit. The spell ignores your target and gives you the targeting hand instead (or casts untargeted if it can)." },
}

---------------------------------------------------------------------------
-- Tri-state conditions:  off -> yes ([key]) -> no ([nokey])
---------------------------------------------------------------------------
ns.UNIT_CONDITIONS = {
    { key = "help",   tip = "The @unit is friendly: you could cast a helpful spell on it.", noTip = "The unit is not friendly, or there is no unit." },
    { key = "harm",   tip = "The @unit is hostile: you could attack it.", noTip = "The unit is not attackable, or there is no unit." },
    { key = "exists", tip = "The @unit exists, e.g. you actually have a focus, or the mouse is over a unit.", noTip = "There is no such unit right now." },
    { key = "dead",   tip = "The @unit is dead. Res macros use this.", noTip = "The unit is alive. [help,nodead] is the classic combo for heals." },
    { key = "party",  tip = "The @unit is in your party.", noTip = "The unit is not in your party." },
    { key = "raid",   tip = "The @unit is in your raid or party.", noTip = "The unit is not in your raid or party." },
}

ns.PLAYER_CONDITIONS = {
    { key = "combat",         tip = "You are in combat.", noTip = "You are out of combat. Handy for /stopmacro [nocombat] or buffing between pulls." },
    { key = "stealth",        tip = "You are stealthed (Stealth, Prowl, Shadowmeld...).", noTip = "You are not stealthed." },
    { key = "mounted",        tip = "You are mounted.", noTip = "You are not mounted." },
    { key = "flying",         tip = "You are currently flying.", noTip = "You are not flying. Use this to avoid dismounting mid-air." },
    { key = "flyable",        tip = "Flying is allowed in this zone.", noTip = "Flying is not allowed here (ground mount time)." },
    { key = "advflyable",     tip = "Skyriding is allowed in this zone.", noTip = "Skyriding is not allowed here." },
    { key = "swimming",       tip = "You are swimming.", noTip = "You are not swimming." },
    { key = "indoors",        tip = "You are indoors.", noTip = "You are not indoors." },
    { key = "outdoors",       tip = "You are outdoors.", noTip = "You are not outdoors." },
    { key = "resting",        tip = "You are in a rest area (inn or capital city).", noTip = "You are not resting." },
    { key = "group",          tip = "You are in a party or a raid.", noTip = "You are solo." },
    { key = "group:raid",     tip = "You are in a raid group.", noTip = "You are not in a raid group." },
    { key = "pet",            tip = "You have an active pet. Add a value with the pet:Name parameter style if needed, e.g. pet:Imp.", noTip = "You have no pet out. [nopet] /cast Call Pet 1" },
    { key = "channeling",     tip = "You are channeling a spell.", noTip = "You are not channeling. Stops a macro from clipping your channel." },
    { key = "petbattle",      tip = "You are in a pet battle.", noTip = "You are not in a pet battle." },
    { key = "vehicleui",      tip = "You are in a vehicle that has its own action bar.", noTip = "You are not in a vehicle UI." },
    { key = "canexitvehicle", tip = "You are in a vehicle you can leave.", noTip = "You cannot leave a vehicle right now." },
    { key = "overridebar",    tip = "An override action bar is active (some quests and encounters replace your bar).", noTip = "No override bar." },
    { key = "possessbar",     tip = "You are controlling another unit (possess bar shown).", noTip = "No possess bar." },
    { key = "extrabar",       tip = "The extra action button is shown.", noTip = "No extra action button." },
}

ns.MODIFIERS = {
    { key = "mod",       tip = "Any modifier key (Shift, Ctrl or Alt) is held.", noTip = "No modifier key is held. Good for the default action at the end." },
    { key = "mod:shift", tip = "Shift is held.", noTip = "Shift is not held." },
    { key = "mod:ctrl",  tip = "Ctrl is held.", noTip = "Ctrl is not held." },
    { key = "mod:alt",   tip = "Alt is held.", noTip = "Alt is not held." },
}

-- Conditions that take a value: key:value. Value box appears next to the chip.
ns.PARAMS = {
    { key = "spec",      default = "1",       tip = "Your active specialization is number N (1-4, in talent UI order). Several: spec:1/3", noTip = "You are not in that specialization." },
    { key = "form",      default = "1",       tip = "You are in shapeshift form / stance N (druid forms, rogue stealth...). [noform] alone means caster or humanoid form. Alias: stance.", noTip = "You are not in that form. Leave the value empty for 'no form at all'." },
    { key = "known",     default = "",        tip = "You know the spell or talent (name or spell ID). Perfect for macros that adapt to your talent choices.", noTip = "You do not know that spell/talent." },
    { key = "equipped",  default = "Shields", tip = "You have an item of that type equipped, e.g. Shields, Daggers, Two-Handed Axes, Fishing Poles.", noTip = "You do not have that item type equipped." },
    { key = "button",    default = "2",       tip = "The macro was activated with mouse button N (1 left, 2 right, 3 middle, 4 and 5 side buttons).", noTip = "Activated by a different button." },
    { key = "actionbar", default = "1",       tip = "Action bar page N is active (the bar you swap with Shift + number or the arrows).", noTip = "A different action bar page is active." },
    { key = "bonusbar",  default = "5",       tip = "Bonus bar N is active. Class and situation specific, e.g. stance or form bars.", noTip = "That bonus bar is not active." },
}

---------------------------------------------------------------------------
-- Command palette
-- kind = "line"      : starts a new line
--        "directive" : goes on the first line of the macro
--        "inline"    : inserted at the cursor (e.g. reset= for castsequence)
---------------------------------------------------------------------------
ns.COMMAND_GROUPS = {
    {
        title = "Directives",
        items = {
            { label = "#showtooltip", insert = "#showtooltip", kind = "directive",
              tip = "Shows the tooltip, icon and cooldown of the spell or item the macro would use right now. Must be the first line. Keep the question-mark icon for a dynamic icon.",
              example = "#showtooltip" },
            { label = "#show", insert = "#show", kind = "directive",
              tip = "Like #showtooltip but without the tooltip. Add a name to force which icon is shown.",
              example = "#show Ice Block" },
        },
    },
    {
        title = "Casting",
        items = {
            { label = "/cast", insert = "/cast ", tip = "Casts a spell (also uses items by name). Takes conditionals and ; separated alternatives: the first clause that is true wins.", example = "/cast [@mouseover,help,nodead][] Flash Heal" },
            { label = "/use", insert = "/use ", tip = "Uses an item by name, item:ID, equipment slot number (13 and 14 are trinkets) or bag and slot. Can also cast spells.", example = "/use 13" },
            { label = "/castsequence", insert = "/castsequence ", tip = "Casts the listed spells in order, one per press. It stays on a spell until it succeeds, so it cannot skip one on cooldown. Combine with reset=.", example = "/castsequence reset=target Corruption, Agony" },
            { label = "/castrandom", insert = "/castrandom ", tip = "Casts a random spell from a comma separated list.", example = "/castrandom Spell A, Spell B" },
            { label = "/userandom", insert = "/userandom ", tip = "Uses a random item or spell from a comma separated list. Fun for toys and mounts.", example = "/userandom Toy A, Toy B" },
            { label = "/stopcasting", insert = "/stopcasting", tip = "Stops your current cast. Place it before an interrupt so it fires even while you are casting.", example = "/stopcasting\n/cast [@focus,harm][] Kick" },
            { label = "/stopspelltarget", insert = "/stopspelltarget", tip = "Cancels a spell that is waiting for a target (the targeting hand)." },
            { label = "/cancelaura", insert = "/cancelaura ", tip = "Removes a buff from you by name.", example = "/cancelaura Ice Block" },
            { label = "/cancelform", insert = "/cancelform", tip = "Leaves your shapeshift form or stance. Often used with a condition.", example = "/cancelform [form:1]" },
            { label = "/dismount", insert = "/dismount", tip = "Dismounts you. Usually guarded so you don't fall to your death.", example = "/dismount [mounted,noflying]" },
            { label = "/leavevehicle", insert = "/leavevehicle", tip = "Leaves the current vehicle." },
        },
    },
    {
        title = "Attack & pet",
        items = {
            { label = "/startattack", insert = "/startattack", tip = "Starts auto-attack on your target (or the given @unit).", example = "/startattack [harm,nodead]" },
            { label = "/stopattack", insert = "/stopattack", tip = "Stops auto-attacking." },
            { label = "/petattack", insert = "/petattack", tip = "Sends your pet to attack.", example = "/petattack [@mouseover,harm][]" },
            { label = "/petfollow", insert = "/petfollow", tip = "Calls your pet back to follow you." },
            { label = "/petassist", insert = "/petassist", tip = "Sets your pet to Assist mode (attacks what you attack)." },
            { label = "/petdefensive", insert = "/petdefensive", tip = "Sets your pet to Defensive mode." },
            { label = "/petpassive", insert = "/petpassive", tip = "Sets your pet to Passive mode." },
            { label = "/petstay", insert = "/petstay", tip = "Tells your pet to stay where it is." },
            { label = "/petautocasttoggle", insert = "/petautocasttoggle ", tip = "Toggles autocast of a pet ability.", example = "/petautocasttoggle Growl" },
        },
    },
    {
        title = "Targeting & markers",
        items = {
            { label = "/target", insert = "/target ", tip = "Targets a unit by name or unit token. Accepts conditionals.", example = "/target [@focus,exists]" },
            { label = "/targetenemy", insert = "/targetenemy", tip = "Cycles to the nearest enemy (like Tab)." },
            { label = "/targetfriend", insert = "/targetfriend", tip = "Cycles to the nearest friendly unit." },
            { label = "/targetlasttarget", insert = "/targetlasttarget", tip = "Re-targets your previous target. Handy after a /target swap." },
            { label = "/cleartarget", insert = "/cleartarget", tip = "Clears your target." },
            { label = "/assist", insert = "/assist ", tip = "Targets the target of a unit.", example = "/assist [@focus]" },
            { label = "/focus", insert = "/focus", tip = "Sets your focus to your target, or the given @unit.", example = "/focus [@mouseover,exists][]" },
            { label = "/clearfocus", insert = "/clearfocus", tip = "Clears your focus." },
            { label = "/tm", insert = "/tm ", tip = "Puts a raid target marker on your target (1 Star ... 8 Skull, 0 clears). In Midnight, macros can only mark 3 units in a very short window.", example = "/tm [@mouseover] 8" },
            { label = "/wm", insert = "/wm ", tip = "Places a world marker (1-8). Pair it with @cursor for instant placement.", example = "/wm [@cursor] 1" },
            { label = "/cwm", insert = "/cwm ", tip = "Clears a world marker, or all of them.", example = "/cwm all" },
        },
    },
    {
        title = "Flow & equipment",
        items = {
            { label = "/stopmacro", insert = "/stopmacro ", tip = "Stops the rest of the macro when its conditions are true.", example = "/stopmacro [nocombat]" },
            { label = "/click", insert = "/click ", tip = "Clicks a named button, e.g. an action button.", example = "/click ActionButton1" },
            { label = "/equip", insert = "/equip ", tip = "Equips an item by name." },
            { label = "/equipslot", insert = "/equipslot ", tip = "Equips an item into a given slot.", example = "/equipslot 13 Trinket Name" },
            { label = "/equipset", insert = "/equipset ", tip = "Equips a saved Equipment Manager set." },
            { label = "/run", insert = "/run ", tip = "Runs one line of Lua. Scripts cannot do protected things like casting or targeting.", example = "/run print('hello')" },
        },
    },
    {
        title = "Chat",
        items = {
            { label = "/s",  insert = "/s ",  tip = "Say. Note: during an active encounter, macros can only talk in group channels." },
            { label = "/y",  insert = "/y ",  tip = "Yell." },
            { label = "/p",  insert = "/p ",  tip = "Party chat." },
            { label = "/i",  insert = "/i ",  tip = "Instance chat (LFG / battleground groups)." },
            { label = "/ra", insert = "/ra ", tip = "Raid chat." },
            { label = "/rw", insert = "/rw ", tip = "Raid warning (leader or assistant)." },
            { label = "/e",  insert = "/e ",  tip = "Custom emote." },
        },
    },
    {
        title = "/castsequence reset",
        items = {
            { label = "reset=target", insert = "reset=target", kind = "inline", tip = "Restart the sequence when you change target. Combine with / : reset=target/combat" },
            { label = "reset=combat", insert = "reset=combat", kind = "inline", tip = "Restart the sequence when you leave combat." },
            { label = "reset=shift",  insert = "reset=shift",  kind = "inline", tip = "Restart the sequence if Shift is held when pressed (also ctrl / alt)." },
            { label = "reset=5",      insert = "reset=5",      kind = "inline", tip = "Restart if you haven't pressed the macro for N seconds. Change the number to taste." },
        },
    },
}
