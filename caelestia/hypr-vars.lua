local home = os.getenv("HOME")

return {
    terminal      = home .. "/.local/kitty.app/bin/kitty",
    browser       = "brave-origin",
    editor        = "code",
    fileExplorer  = "nautilus --new-window",
    audioSettings = "pavucontrol",

    -- Blur windows on special workspaces (scratchpad, music, etc.) like normal ones
    blurSpecialWs = true,

    -- Allow boosting past 100% with the volume keys, like GNOME's over-amplification
    volumeMax     = 150,

    cursorTheme   = "Bibata-Modern-Ice",
    cursorSize    = 20,
    sleepGestureCmd = "systemctl suspend",

    -- Swipe left/right between workspaces with three fingers (upstream uses four)
    workspaceSwipeFingers = 3,

    -- Alt+Tab is handled by the GNOME-style switcher (see hypr-user.lua)
    kbWindowCycleNext = "",
    kbWindowCyclePrev = "",

    -- Print opens the slurp-based snipping tool (see hypr-user.lua); Shift+Print grabs the whole screen
    kbScreenshot      = "SHIFT + Print",
}
