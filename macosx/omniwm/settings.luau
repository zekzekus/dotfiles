--!strict
-- OmniWM 0.9.7 (Tahoe). Keep workspace identities stable across reloads.
local settings: OmniWMSettings = {
    general = {
        defaultLayoutType = "niri",
        animationSpeed = 1.25,
        workspaceSwitchWrapAround = false,
        ipcEnabled = false,
    },
    clipboard = { historyEnabled = false },
    quakeTerminal = { enabled = false },
    workspaceBar = { enabled = false },
    focus = { followsMouse = false, moveMouseToFocusedWindow = false },
    gaps = { size = 10 },
    niri = {
        centerFocusedColumn = "onOverflow",
        singleWindowFit = "container_primary_span",
        defaultContainerPrimarySpan = 2 / 3,
        containerPrimarySpanPresets = { 1 / 3, 1 / 2, 2 / 3, 1 },
        resizeStepPercent = 10,
    },
    -- Kanagawa crystalBlue for tiles, autumnYellow for floating windows.
    borders = {
        enabled = true,
        width = 1,
        aboveWindows = true,
        color = { red = 126 / 255, green = 156 / 255, blue = 216 / 255, alpha = 1 },
        floatingColor = { red = 226 / 255, green = 192 / 255, blue = 141 / 255, alpha = 1 },
    },
    appearance = { tabRailPosition = "top", tabRailAppIcons = true },
    -- macOS already uses three-finger swipes for Spaces and Mission Control.
    gestures = {
        scrollEnabled = true,
        fingerCount = 4,
        scrollModifierKey = "commandShift",
        workspaceSwipeEnabled = true,
        workspaceSwipeFingerCount = 4,
        workspaceSwipeAxis = "vertical",
        workspaceSwipeEdgeBehavior = "none",
    },
    workspaces = {
        { name = "1", id = "E1595645-D75B-4656-868B-B9855F54C0F7", layoutType = "niri", monitorAssignment = { type = "main" } },
        { name = "2", id = "6B8B149C-3C41-49EB-B55E-BCE877BA41D1", layoutType = "niri", monitorAssignment = { type = "main" } },
        { name = "3", id = "8DE3F773-432B-4786-BC78-7393FD54FDDE", layoutType = "niri", monitorAssignment = { type = "main" } },
        { name = "4", id = "CA9A46AB-E87A-4DD1-92A6-54EA57A5537C", layoutType = "niri", monitorAssignment = { type = "main" } },
        { name = "5", id = "44BFA739-411A-4102-9ED0-F62FA4585288", layoutType = "niri", monitorAssignment = { type = "main" } },
    },
    appRules = {
        { bundleId = "com.superlogical.rex", axSubrole = "AXStandardWindow", layout = "tile" },
        { bundleId = "com.mitchellh.ghostty", layout = "float" },
        { bundleId = "com.1password.1password", layout = "float" },
        { bundleId = "net.imput.helium", titleRegex = "(?i)^picture.?in.?picture$|^Meet - ", layout = "float" },
    },
    -- An explicit list drops stock global shortcuts. Keep Resume available
    -- even when the script bindings in init.luau are paused.
    hotkeys = {
        { id = "toggleShortcutPause", binding = "Left Command+Escape" },
        { id = "undo", binding = "Unassigned" },
        { id = "redo", binding = "Unassigned" },
    },
}
return settings
