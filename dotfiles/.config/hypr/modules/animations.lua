-- =========================================================
-- Curves
-- =========================================================
local hl = _G.hl

hl.curve("myBezier", {
    type = "bezier",
    points = { 
        {0.05, 0.9}, 
        {0.1, 1.05} 
    },
})

-- =========================================================
-- Animations Config
-- =========================================================

-- Ensure animations are enabled globally
hl.config({
    animations = {
        enabled = true,
    }
})

hl.animation({
    leaf = "windows",
    enabled = true,
    speed = 7,
    bezier = "myBezier",
})

hl.curve("smoothOut", {
    type = "bezier",
    points = {
        {0.4, 0},
        {0.2, 1},
    },
})

hl.animation({
    leaf = "windowsIn",
    enabled = true,
    speed = 7,
    bezier = "myBezier",
    style = "popin 80%", 
})

hl.animation({
    leaf = "windowsOut",
    enabled = true,
    speed = 7,
    bezier = "myBezier",
    style = "slide",
})

hl.animation({
    leaf = "border",
    enabled = true,
    speed = 10,
    bezier = "default",
})

hl.animation({
    leaf = "borderangle",
    enabled = true,
    speed = 8,
    bezier = "default",
})

hl.animation({
    leaf = "fade",
    enabled = true,
    speed = 7,
    bezier = "default",
})

hl.animation({
    leaf = "workspaces",
    enabled = true,
    speed = 6,
    bezier = "smoothOut",
    style = "slide",
})

