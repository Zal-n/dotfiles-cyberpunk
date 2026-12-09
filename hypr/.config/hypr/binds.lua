local mainMod = "SUPER" -- Sets "Windows" key as main modifier

local function quickshell(action)
	return hl.dsp.exec_cmd("quickshell ipc call shell " .. action)
end

local function dispatch(action)
	return hl.dsp.exec_cmd("hyprctl dispatch " .. action)
end

-- Quickshell desktop actions
hl.bind(mainMod .. " + T", quickshell("launchTerminal"))
hl.bind(mainMod .. " + D", quickshell("launchBrowser"))
hl.bind(mainMod .. " + A", quickshell("toggleLauncher"))
hl.bind(mainMod .. " + C", quickshell("toggleControlCenter"))
hl.bind(mainMod .. " + W", quickshell("toggleWallpaperPicker"))
hl.bind(mainMod .. " + E", quickshell("launchFileManager"))
hl.bind(mainMod .. " + X", quickshell("togglePowerMenu"))

-- Window actions
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ action = "toggle" }))
hl.bind(mainMod .. " + M", dispatch("fullscreen 0"))
hl.bind(mainMod .. " + O", dispatch("overview:toggle"))
hl.bind(mainMod .. " + R", dispatch("resizeactive 100 0"))
hl.bind(mainMod .. " + SHIFT + R", dispatch("resizeactive -100 0"))
hl.bind(mainMod .. " + CTRL + SHIFT + R", dispatch("resizeactive 0 100"))
hl.bind(mainMod .. " + minus", dispatch("resizeactive -100 0"))
hl.bind(mainMod .. " + equal", dispatch("resizeactive 100 0"))
hl.bind(mainMod .. " + SHIFT + minus", dispatch("resizeactive 0 -100"))
hl.bind(mainMod .. " + SHIFT + equal", dispatch("resizeactive 0 100"))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + comma", dispatch("layoutmsg togglesplit"))
hl.bind(mainMod .. " + period", hl.dsp.window.pseudo())

-- Focus and move windows
for _, direction in ipairs({ "left", "right", "up", "down" }) do
	hl.bind(mainMod .. " + " .. direction, hl.dsp.focus({ direction = direction }))
	hl.bind(mainMod .. " + SHIFT + " .. direction, hl.dsp.window.move({ direction = direction }))
	hl.bind(mainMod .. " + CTRL + " .. direction, hl.dsp.window.move({ direction = direction }))
end
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + CTRL + H", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + CTRL + J", hl.dsp.window.move({ direction = "down" }))
hl.bind(mainMod .. " + CTRL + K", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + CTRL + L", hl.dsp.window.move({ direction = "right" }))

-- Workspaces and adjacent-workspace movement
for i = 1, 4 do
	hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = i }))
	hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mainMod .. " + Page_Down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + Page_Up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + U", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + I", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + CTRL + Page_Down", dispatch("movetoworkspace e+1"))
hl.bind(mainMod .. " + CTRL + Page_Up", dispatch("movetoworkspace e-1"))
hl.bind(mainMod .. " + CTRL + U", dispatch("movetoworkspace e+1"))
hl.bind(mainMod .. " + CTRL + I", dispatch("movetoworkspace e-1"))
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Mouse resize/move, screenshots, and monitor power
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
--[[
hl.bind("Print", hl.dsp.exec_cmd(
	"mkdir -p \"$HOME/Pictures/Screenshots\" && grim -g \"$(slurp)\" \"$HOME/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png\""
))
--]]
hl.bind("Print", hl.dsp.exec_cmd("hyprscreenshot --notify"))
hl.bind(mainMod .. " + SHIFT + P", dispatch("dpms off"))

-- Compositor session
hl.bind(mainMod .. " + SHIFT + E", dispatch("exit"))

-- Multimedia keys
hl.bind("XF86AudioRaiseVolume", quickshell("volumeUp"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", quickshell("volumeDown"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", quickshell("toggleMute"), { locked = true, repeating = true })
hl.bind("XF86AudioMicMute", quickshell("toggleMicMute"), { locked = true, repeating = true })
hl.bind(
	"XF86MonBrightnessUp",
	hl.dsp.exec_cmd("brightnessctl --class=backlight set +10%"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86MonBrightnessDown",
	hl.dsp.exec_cmd("brightnessctl --class=backlight set 10%-"),
	{ locked = true, repeating = true }
)
hl.bind("XF86AudioNext", quickshell("mediaNext"), { locked = true })
hl.bind("XF86AudioPause", quickshell("mediaStop"), { locked = true })
hl.bind("XF86AudioPlay", quickshell("mediaPlayPause"), { locked = true })
hl.bind("XF86AudioPrev", quickshell("mediaPrevious"), { locked = true })
