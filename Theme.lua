local _, ns = ...

-- Core palette
ns.THEME = {
    bg     = { 0.075, 0.065, 0.055, 0.97 },
    field  = { 0.040, 0.040, 0.040, 0.95 },
    border = { 0.210, 0.185, 0.150, 1 },
    gold   = { 1, 0.82, 0 },
}

-- Button / chip states
--   off = idle, yes = condition enabled, no = condition negated, sel = selected
ns.TOGGLE_COLORS = {
    off = { bg = { 0.100, 0.090, 0.080, 1 }, border = { 0.240, 0.210, 0.170, 1 }, text = { 1, 0.82, 0 } },
    yes = { bg = { 0.080, 0.240, 0.100, 1 }, border = { 0.200, 0.650, 0.250, 1 }, text = { 0.85, 1, 0.85 } },
    no  = { bg = { 0.300, 0.080, 0.080, 1 }, border = { 0.750, 0.240, 0.240, 1 }, text = { 1, 0.85, 0.85 } },
    sel = { bg = { 0.200, 0.160, 0.050, 1 }, border = { 1.000, 0.820, 0.000, 1 }, text = { 1, 1, 1 } },
}

-- Small helpers derived from the palette
ns.COLORS = {
    muted = { 0.62, 0.58, 0.52 },
    warn  = { 1, 0.55, 0.2 },
    bad   = { 1, 0.35, 0.35 },
    good  = { 0.55, 1, 0.55 },
}

ns.HEX = {
    gold  = "|cffffd100",
    muted = "|cff9e9485",
    good  = "|cff8cff8c",
    bad   = "|cffff7070",
    white = "|cffffffff",
}
