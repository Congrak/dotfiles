-- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
-- RACZ - Hyprland Window Rules .lua 	                 --
-- Created by Congrak   				 --
-- Github: https://github.com/Congrak 			 --
-- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
--

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
-- and https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/

-- Example window rules that are useful

local suppressMaximizeRule = hl.window_rule({
    -- Ignore maximize requests from all apps. You'll probably like this.
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

hl.window_rule({
    -- Fix some dragging issues with XWayland
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Layer rules also return a handle.
-- local overlayLayerRule = hl.layer_rule({
--     name  = "no-anim-overlay",
--     match = { namespace = "^my-overlay$" },
--     no_anim = true,
-- })
-- overlayLayerRule:set_enabled(false)

-- Hyprland-run windowrule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

-- Zen Browser windowrule
hl.window_rule({
    name  = "zen-glass",
    match = { class = "zen*" },
    
    opacity = "0.78 override 0.85 override",
})


-- Apple Music windowrule
hl.window_rule({
    name  = "apple-music-glass",
    match = { class = "^apple-music-linux$" },

    opacity = "0.79 override 0.79 override",
})

-- Antigravity windowrule
hl.window_rule({
	name = "antigravity-ide",
	match = { class = "^antigravity-ide$" },
	
	opacity = "0.79 override 0.79 override",
})

-- Discord windowrule
hl.window_rule({
	name = "discord",
	match = { class = "^discord$" },
	
	opacity = "0.79 override 0.79 override",
})

-- Obsidian windowrule
hl.window_rule({
	name = "obsidian",
	match = { class = "^md\\.obsidian\\.Obsidian$" },
	
	opacity = "0.79 override 0.79 override",
})

-- Opening effect drawn by AGS: it has its own animation
hl.layer_rule({
	name = "island-reveal",
	match = { namespace = "^island-reveal$" },

	no_anim = true,
})
