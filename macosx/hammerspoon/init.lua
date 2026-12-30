-- -----------------
-- stolen from https://github.com/exark/dotfiles/tree/master/.hammerspoon
-- -----------------

local hs = hs
local hyper = {"cmd", "alt", "ctrl", "shift"}
local appkey = {"alt", "ctrl", "shift"}

-- Mouse circle example from getting started guide.
-- This places a red circle around the mouse pointer (because I lose it a lot)
local mouseCircle = nil
local mouseCircleTimer = nil

local function mouseHighlight()
  -- Delete an existing highlight if it exists
  if mouseCircle then
    mouseCircle:delete()
    if mouseCircleTimer then
      mouseCircleTimer:stop()
    end
  end
  -- Get the current co-ordinates of the mouse pointer
  local mousepoint = hs.mouse.get()
  -- Prepare a big red circle around the mouse pointer
  mouseCircle = hs.drawing.circle(hs.geometry.rect(mousepoint.x-40, mousepoint.y-40, 80, 80))
  mouseCircle:setStrokeColor({["red"]=1,["blue"]=0,["green"]=0,["alpha"]=1})
  mouseCircle:setFill(false)
  mouseCircle:setStrokeWidth(5)
  mouseCircle:show()

  -- Set a timer to delete the circle after 3 seconds
  mouseCircleTimer = hs.timer.doAfter(2, function() mouseCircle:delete() end)
end

local function showHelp()
  local helpstr = [[Hyper                     ⌘⌥⌃⇧
  Applications                  ⌥⌃⇧

  Find pointer            Hyper-W]]
  hs.alert.show(helpstr)
end

--and magic (from getting started guide):
local function reloadConfig(files)
  local doReload = false
  for _,file in pairs(files) do
    if file:sub(-4) == ".lua" then
      doReload = true
    end
  end
  if doReload then
    hs.reload()
  end
end
hs.pathwatcher.new(os.getenv("HOME") .. "/.hammerspoon/", reloadConfig):start()
hs.alert.show("Config loaded")

-- Application shortcuts
hs.hotkey.bind(hyper, "o", function() hs.application.launchOrFocus("Roam Research") end)
hs.hotkey.bind(appkey, "b", function() hs.application.launchOrFocus("Safari") end)
hs.hotkey.bind(appkey, "t", function() hs.application.launchOrFocus("Ghostty") end)
hs.hotkey.bind(appkey, "m", function() hs.application.launchOrFocus("Slack") end)
hs.hotkey.bind(appkey, "n", function() hs.application.launchOrFocus("Logseq") end)
hs.hotkey.bind(appkey, "o", function() hs.application.launchOrFocus("Things3") end)

hs.hotkey.bind(hyper, "a", function()
  hs.application.launchOrFocus("Safari")
  hs.application.launchOrFocus("Ghostty")
  hs.application.launchOrFocus("Slack")
  hs.application.launchOrFocus("Craft")
  hs.application.launchOrFocus("Things3")
end)

hs.hotkey.bind(hyper, "w", mouseHighlight)
hs.hotkey.bind(hyper, "q", showHelp)
hs.hotkey.bind(hyper, "r", function() hs.reload() end)
