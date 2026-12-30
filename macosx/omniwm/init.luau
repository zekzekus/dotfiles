--!strict
-- Use the logical left Command after Karabiner's device-specific swaps.
local mod = "Left Command+"
local shift = mod .. "Shift+"
local bind = omniwm.keymap.set
local cmd = omniwm.cmd
local held = { repeatWhileHeld = true }

bind(mod .. "H", cmd.focus("left"), held)
bind(mod .. "J", cmd.focusWindowOrWorkspaceDown(), held)
bind(mod .. "K", cmd.focusWindowOrWorkspaceUp(), held)
bind(mod .. "L", cmd.focus("right"), held)
bind(shift .. "H", cmd.moveColumn("left"), held)
bind(shift .. "J", cmd.moveWindowDown(), held)
bind(shift .. "K", cmd.moveWindowUp(), held)
bind(shift .. "L", cmd.moveColumn("right"), held)

bind(mod .. "R", cmd.cycleSize("forward"))
bind(shift .. "R", cmd.cycleWindowSecondarySpan("forward"))
bind(mod .. "F", cmd.toggleContainerFullPrimarySpan())
bind(mod .. "Minus", cmd.setContainerPrimarySpan("-10%"), held)
bind(mod .. "Equal", cmd.setContainerPrimarySpan("+10%"), held)
bind(shift .. "Minus", cmd.setWindowSecondarySpan("-10%"), held)
bind(shift .. "Equal", cmd.setWindowSecondarySpan("+10%"), held)

bind("Left Option+J", cmd.toggleColumnTabbed())
bind("Left Option+P", cmd.consumeOrExpelWindowRight())
bind("Left Option+V", cmd.toggleFocusedWindowFloating())
bind(mod .. "O", cmd.toggleOverview())
bind("Control+Option+Tab", cmd.toggleOverview())
bind(mod .. "Q", cmd.closeFocusedWindow())

for i = 1, 5 do
    bind(mod .. i, cmd.switchWorkspace(i))
    bind(shift .. i, cmd.moveColumnToWorkspace(i))
end

local open = omniwm.act.openApp
bind(mod .. "Return", open("com.superlogical.rex"))
bind(mod .. "B", open("net.imput.helium"))
bind(mod .. "E", open("com.apple.finder"))
bind(mod .. "P", open("com.1password.1password"))
