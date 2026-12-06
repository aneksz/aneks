if hl.plugin.hyprglass then
    local hg = hl.plugin.hyprglass

    hg.config({
        default_theme = "dark",
        default_preset = "apple",
        tint_color = 0x8899aa22,

        brightness = 0.9,
        dark = { brightness = 0.82 },
        light = { adaptive_boost = 0.5 },

        layers = { enabled = true },
    })


  pcall(hl.config, {
    plugin = {
        hyprfocus = {
            keyboard_focus_animation = "slide",
            mouse_focus_animation    = "slide",
            slide_height = 4,
        },
    },
})

if hl.plugin.scrolloverview then
    hl.config({
        plugin = {
            scrolloverview = {
                gesture_distance = 300,
                scale = 0.5,
                workspace_gap = 100,
                layout = "vertical",
                wallpaper = 2, -- 0: global only, 1: per-workspace only, 2: both
                wallpaper_layer = "auto", -- auto, background, or bottom
                shadow = { enabled = true, range = 50 }
            },
        },
    })
end

    -- Layer surfaces: each call whitelists the namespace and configures it
    hg.layer("quickshell:bezel", { preset = "ui", mask_threshold = 0.3 })
    hg.layer("debug-panel", { exclude = true })

    -- Presets
    hg.preset("clear", {
        glass_opacity = 0.8,
        blur_strength = 1.5,
        dark = { brightness = 0.7 },
        light = { brightness = 1.2 },
    })

    hg.preset("apple", {
    blur_strength         = 2.2,
    blur_iterations       = 3,
    refraction_strength   = 0.55,
    chromatic_aberration  = 0.3,
    fresnel_strength      = 0.5,
    specular_strength     = 0.75,
    edge_thickness        = 0.05,
    lens_distortion       = 0.3,
    dark  = { brightness = 0.82, contrast = 0.90, saturation = 0.80, vibrancy = 0.15, adaptive_dim   = 0.4 },
    light = { brightness = 1.12, contrast = 0.92, saturation = 0.85, vibrancy = 0.12, adaptive_boost = 0.4 },
})



    hg.preset("contrasted", {
        inherits = "high_contrast",
        contrast = 1.2,
        adaptive_dim = 1.5,
        dark = { tint_color = 0x02142aa9 },
    })
end

