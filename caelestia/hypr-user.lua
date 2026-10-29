local home = os.getenv("HOME")

-- The display manager's session PATH lacks ~/.local/bin, where qs, caelestia and friends live
local path = os.getenv("PATH") or "/usr/local/bin:/usr/bin:/bin"
if not path:find(home .. "/.local/bin", 1, true) then
    hl.env("PATH", home .. "/.local/bin:" .. path)
end
hl.env("CAELESTIA_LIB_DIR", home .. "/.local/lib/caelestia")
-- Quickshell's own Qt has no platform theme, so tell it which icon theme to use
hl.env("QS_ICON_THEME", "Papirus-Dark")
hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("HYPRCURSOR_SIZE", "20")

-- Caelestia defaults to scale 1, which is far too small on the 3K laptop panel
hl.monitor({ output = "eDP-1", mode = "3072x1920@120", position = "0x0", scale = 1.6 })
hl.monitor({ output = "",      mode = "preferred",     position = "auto", scale = "auto" })

-- Written by the Displays app (nwg-displays); overrides the defaults above when present
pcall(require, "monitors")
pcall(require, "workspaces")

hl.on("hyprland.start", function()
    -- Upstream starts polkit-gnome from an Arch-only path; use the KDE agent that Ubuntu has
    hl.exec_cmd("/usr/lib/x86_64-linux-gnu/libexec/polkit-kde-authentication-agent-1")
    hl.exec_cmd(home .. "/.local/bin/waybar-respawn")
    hl.exec_cmd("qs -c overview -d")
    -- Show the side bar on the laptop panel when no external monitor is connected
    hl.exec_cmd(home .. "/.local/bin/bar-screens")
    -- Vicinae launcher daemon (GNOME Activities-style search on Super+Space); started here
    -- rather than via its systemd unit so it doesn't also run in GNOME
    hl.exec_cmd(home .. "/.local/bin/vicinae server")
    -- GNOME Settings hides its Bluetooth panel unless gsd-rfkill is on D-Bus (GNOME-only autostart)
    hl.exec_cmd("/usr/libexec/gsd-rfkill")
    -- Mirror GNOME Settings > Power (Screen Blank, Automatic Suspend) into Caelestia's idle config
    hl.exec_cmd(home .. "/.local/bin/idle-sync")
end)

-- GNOME habits
hl.config({
    general = {
        resize_on_border        = true,
        extend_border_grab_area = 15,
        hover_icon_on_border    = true,
    },
})

hl.bind("ALT + F4", hl.dsp.window.close())
hl.bind("SUPER + I", hl.dsp.global("caelestia:nexus"))
hl.bind("SUPER + Tab", hl.dsp.global("overview:toggle"))
hl.bind("SUPER + B", hl.dsp.exec_cmd(home .. "/.local/bin/bar-mode toggle"))
-- Lock and turn the screens off now (Super+L just locks; idle-sync blanks a locked screen after 3 min)
hl.bind("CTRL + SUPER + L", hl.dsp.exec_cmd(home .. "/.local/bin/screen-off"))
-- Vicinae search. Bound here rather than in Vicinae's own settings: its shortcut goes through a
-- Wayland hotkey protocol that Hyprland doesn't treat as a bind, so the Caelestia Super-tap
-- launcher would open too
hl.bind("SUPER + Space", hl.dsp.exec_cmd(home .. "/.local/bin/vicinae toggle"))
hl.layer_rule({ match = { namespace = "^vicinae$" }, animation = "popin 90%", blur = true })

-- Snipping tool: Caelestia's own area picker treats mouse drags as clicks here, so use slurp
hl.bind("Print", hl.dsp.exec_cmd(home .. "/.local/bin/snip"))
-- No fade-out for slurp's selection or the hyprpicker freeze, otherwise grim captures the
-- fading selection border and dim
hl.layer_rule({ match = { namespace = "^(selection|hyprpicker)$" }, no_anim = true })

-- Volume keys go through the shell (services/Audio.qml) so they follow the same curve as the
-- volume slider; upstream's wpctl steps are linear in PipeWire volume, which is all-or-nothing here
hl.unbind("XF86AudioRaiseVolume")
hl.unbind("XF86AudioLowerVolume")
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("qs -c caelestia ipc call audio raise"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("qs -c caelestia ipc call audio lower"), { locked = true, repeating = true })

-- GNOME-style window switcher (quickshell overview config); releasing Alt picks the window
hl.bind("ALT + Tab", hl.dsp.global("switcher:next"), { repeating = true })
hl.bind("ALT + SHIFT + Tab", hl.dsp.global("switcher:prev"), { repeating = true })
hl.bind("ALT + ALT_L", hl.dsp.global("switcher:commit"), { release = true })

-- Caelestia's opacity rule skips all fullscreen modes, which includes maximized windows;
-- keep maximized windows translucent (and blurred) so only true fullscreen is solid
hl.window_rule({ match = { fullscreen_state_internal = 1 }, opacity = require("variables").windowOpacity .. " override" })

-- HyprMod managed settings (kept last so they override everything above)
require("hyprland-gui")

-- Caelestia gives single-window workspaces their own outer gap (singleWindowGapsOut);
-- make them use the normal gap instead, so HyprMod's gaps_out applies everywhere
local gaps_out = hl.get_config("general:gaps_out")
local single = type(gaps_out) == "table" and gaps_out.top or gaps_out
hl.workspace_rule({ workspace = "w[tv1]s[false]", gaps_out = single })
hl.workspace_rule({ workspace = "f[1]s[false]", gaps_out = single })
