import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import "./components"
import "./components/topbar"
import "./services"

ShellRoot {
    id: root

    property bool controlCenterOpen: false
    property bool launcherOpen: false
    property bool settingsOpen: false
    property bool powerMenuOpen: false
    property bool wallpaperPickerOpen: false
    property var defaultApps: ({})
    readonly property var defaultConfig: ({
        "theme": {
            "bg": "#0a0b10",
            "surface": "#121520",
            "surfaceAccent": "#1a1e2d",
            "cyan": "#00f0ff",
            "magenta": "#ff0055",
            "yellow": "#ffe600",
            "fg": "#e0e6ed",
            "fgDim": "#565f89",
            "fontFamily": "JetBrainsMono Nerd Font"
        },
        "desktop": {
            "wallpaper": "",
            "barHeight": 38,
            "cornerCutSize": 25,
            "cornerCutSizeSmall": 15,
            "toastPosition": "bottom-center",
            "powerMenu": {
                "position": "bottom-center",
                "holdTime": 1500,
                "entries": [
                    { "id": "poweroff", "label": "POWER OFF", "key": "x" },
                    { "id": "restart", "label": "RESTART", "key": "r" },
                    { "id": "lock", "label": "LOCK", "key": "l" },
                    { "id": "logout", "label": "LOGOUT", "key": "o" },
                    { "id": "exit-compositor", "label": "EXIT COMPOSITOR", "key": "e" }
                ]
            },
            "controlCenter": {
                "width": 420,
                "height": 520,
                "columns": 12,
                "rowHeight": 64,
                "moduleGap": 4,
                "modules": [
                    { "id": "wifi", "type": "wifi", "x": 0, "y": 0, "w": 6, "h": 2 },
                    { "id": "audio", "type": "audio", "x": 6, "y": 0, "w": 6, "h": 2 },
                    { "id": "microphone", "type": "microphone", "x": 0, "y": 2, "w": 4, "h": 2 },
                    { "id": "brightness", "type": "brightness", "x": 4, "y": 2, "w": 8, "h": 2 },
                    { "id": "bluetooth", "type": "bluetooth", "x": 0, "y": 4, "w": 4, "h": 2 },
                    { "id": "background-apps", "type": "background_apps", "x": 4, "y": 4, "w": 8, "h": 2 }
                ]
            }
        },
        "topbar": {
            "left": [
                { "id": "logo", "preset": "sys" },
                { "id": "workspaceDisplay", "preset": "dots" }
            ],
            "center": [
                { "id": "clock", "preset": "time-date" }
            ],
            "right": [
                { "id": "battery", "preset": "status-label", "device": "BAT0" },
                { "id": "audio", "preset": "icon-volume", "sink": "@DEFAULT_AUDIO_SINK@" },
                { "id": "wifi", "preset": "icon-signal" },
                { "id": "settings", "preset": "default" },
                { "id": "controlCenter", "preset": "default" }
            ]
        },
        "hardware": {
            "brightnessDevice": "intel_backlight",
            "audioSink": "@DEFAULT_AUDIO_SINK@"
        },
        "defaultApps": {
            "browser": ["zen-browser"],
            "terminal": ["kitty"],
            "launcher": ["quickshell", "ipc", "call", "shell", "toggleLauncher"],
            "fileManager": ["kitty", "-e", "yazi"],
            "editor": ["code"]
        }
    })
    property var config: ({})
    property var topbarPresets: ({})
    property var inputCommandQueue: []
    property var brightnessCommandQueue: []
    property string brightnessCommandError: ""
    property string pendingConfigText: ""
    property bool suppressConfigReloadToast: false

    FileView {
      id: configFile
      path: Qt.resolvedUrl(Quickshell.env("HOME") + "/.config/quickshell/config.json")
      blockLoading: true

      watchChanges: true
      onLoaded: root.loadJson()
      onFileChanged: {
        wallpaperConfigWriteTimer.stop();
        root.pendingConfigText = "";
        var showReloadToast = !root.suppressConfigReloadToast;
        root.suppressConfigReloadToast = false;
        configWriteToastGuard.stop();
        configFile.reload();
        if (showReloadToast) {
          reloadToast.showToast("CONFIG // RELOADED", false);
        }
      }
      onLoadFailed: root.createDefaultConfig(error)
    }

    FileView {
      id: topbarPresetsFile
      path: Qt.resolvedUrl(Quickshell.env("HOME") + "/.config/quickshell/presets/topbar.json")
      blockLoading: true
      watchChanges: true

      onLoaded: root.loadTopbarPresets()
      onFileChanged: {
        topbarPresetsFile.reload();
        reloadToast.showToast("PRESETS // RELOADED", false);
      }
      onLoadFailed: {
        console.log("TopBar presets load error: " + FileViewError.toString(error));
        reloadToast.showToast("PRESETS // LOAD ERROR", true);
      }
    }

    function loadJson() {
        try {
            var rawText = typeof configFile.text === "function" ? configFile.text() : configFile.text;
            if (!rawText || rawText.trim().length === 0) {
                throw new Error("configuration file is empty");
            }

            var parsed = JSON.parse(rawText);
            if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
                throw new Error("configuration root must be an object");
            }
            root.applyConfig(parsed);
        } catch (e) {
            console.log("JSON config parse error: " + e);
            reloadToast.showToast("CONFIG // PARSE ERROR", true);
        }
    }

    function applyConfig(newConfig) {
      root.config = newConfig;
      root.defaultApps = newConfig.defaultApps ?? root.defaultConfig.defaultApps;
      Theme.rawConfig = newConfig;
    }

    function loadTopbarPresets() {
      try {
        var rawText = typeof topbarPresetsFile.text === "function" ? topbarPresetsFile.text() : topbarPresetsFile.text;
        var parsed = JSON.parse(rawText);
        if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
          throw new Error("TopBar presets root must be an object");
        }
        root.topbarPresets = parsed;
      } catch (e) {
        console.log("TopBar presets parse error: " + e);
        reloadToast.showToast("PRESETS // PARSE ERROR", true);
      }
    }

    function saveConfig(newConfig, deferWrite) {
      root.applyConfig(newConfig);
      root.pendingConfigText = JSON.stringify(newConfig, null, 2);
      if (deferWrite) {
        wallpaperConfigWriteTimer.restart();
        return;
      }
      wallpaperConfigWriteTimer.stop();
      root.writePendingConfig();
    }

    function writePendingConfig() {
      if (!root.pendingConfigText) return;
      var configText = root.pendingConfigText;
      root.pendingConfigText = "";
      root.suppressConfigReloadToast = true;
      configWriteToastGuard.restart();
      configFile.setText(configText);
    }

    Timer {
      id: wallpaperConfigWriteTimer
      interval: 120
      onTriggered: root.writePendingConfig()
    }

    Timer {
      id: configWriteToastGuard
      interval: 1000
      onTriggered: root.suppressConfigReloadToast = false
    }

    function createDefaultConfig(error) {
      if (error !== FileViewError.FileNotFound) {
        console.log("JSON config load error: " + FileViewError.toString(error));
        return;
      }

      var defaults = JSON.parse(JSON.stringify(root.defaultConfig));
      root.applyConfig(defaults);
      configFile.setText(JSON.stringify(defaults, null, 2));
    }


    IpcHandler {
      target: "shell"

      function toggleControlCenter() { topbar.closePopups(); root.controlCenterOpen = !root.controlCenterOpen; }
      function openControlCenter() { topbar.closePopups(); root.controlCenterOpen = true; }
      function closeControlCenter() { root.controlCenterOpen = false; }

      function toggleLauncher() { root.launcherOpen = !root.launcherOpen; }
      function openLauncher() { root.launcherOpen = true; }
      function closeLauncher() { root.launcherOpen = false; }

      function toggleSettings() { root.settingsOpen = !root.settingsOpen; }
      function launchDefaultApp(app: string) { root.launchDefaultApp(app); }
      function launchBrowser() { root.launchDefaultApp("browser"); }
      function launchTerminal() { root.launchDefaultApp("terminal"); }
      function launchLauncher() { root.launchDefaultApp("launcher"); }
      function launchFileManager() { root.launchDefaultApp("fileManager"); }
      function launchEditor() { root.launchDefaultApp("editor"); }
      function runSystemAction(action: string) { root.runSystemAction(action); }
      function volumeUp() { root.runInputCommand(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "0.1+", "-l", "1.0"]); }
      function volumeDown() { root.runInputCommand(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "0.1-"]); }
      function toggleMute() { root.runInputCommand(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]); }
      function toggleMicMute() { root.runInputCommand(["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]); }
      function brightnessUp() { root.changeBrightness("+10%"); }
      function brightnessDown() { root.changeBrightness("10%-"); }
      function mediaPlayPause() { root.runInputCommand(["playerctl", "play-pause"]); }
      function mediaStop() { root.runInputCommand(["playerctl", "stop"]); }
      function mediaPrevious() { root.runInputCommand(["playerctl", "previous"]); }
      function mediaNext() { root.runInputCommand(["playerctl", "next"]); }
      function setDefaultApp(app: string, commandJson: string) {
        root.setDefaultApp(app, commandJson);
      }
      function resetDefaultApp(app: string) {
        root.resetDefaultApp(app);
      }
      function openPowerMenu() { root.powerMenuOpen = true; }
      function closePowerMenu() { root.powerMenuOpen = false; }
      function togglePowerMenu() { root.powerMenuOpen = !root.powerMenuOpen; }
      function toggleWallpaperPicker() {
        var shouldOpen = !root.wallpaperPickerOpen;
        root.closeTransientWindows();
        root.wallpaperPickerOpen = shouldOpen;
      }
      function openWallpaperPicker() {
        root.closeTransientWindows();
        root.wallpaperPickerOpen = true;
      }
      function closeWallpaperPicker() { root.wallpaperPickerOpen = false; }

      function getConfig() { return root.config; }
    }

    function closeTransientWindows() {
      root.controlCenterOpen = false;
      root.launcherOpen = false;
      root.settingsOpen = false;
      root.powerMenuOpen = false;
      root.wallpaperPickerOpen = false;
      topbar.closePopups();
      WifiController.closeConnectModal();
      BluetoothController.popupOpen = false;
    }

    Process {
      id: defaultAppProcess
      onExited: function(exitCode) {
        if (exitCode !== 0) {
          reloadToast.showToast("APP // LAUNCH FAILED", true);
        }
      }
    }

    Process {
      id: systemActionProcess
      onExited: function(exitCode) {
        if (exitCode !== 0) {
          reloadToast.showToast("SYSTEM // ACTION FAILED", true);
        }
      }
    }

    Process {
      id: inputActionProcess
      onExited: function(exitCode) {
        if (exitCode !== 0) {
          reloadToast.showToast("INPUT // ACTION FAILED", true);
        }
        Qt.callLater(root.startNextInputCommand);
      }
    }

    Process {
      id: brightnessActionProcess
      stderr: StdioCollector {
        onStreamFinished: root.brightnessCommandError = text.trim()
      }
      onExited: function(exitCode) {
        if (exitCode !== 0) {
          var detail = root.brightnessCommandError;
          console.warn("Brightness action failed (" + exitCode + "): " + detail);
          root.showErrorToast(detail ? "BRIGHTNESS // " + detail : "BRIGHTNESS // ACTION FAILED");
        }
        root.brightnessCommandError = "";
        Qt.callLater(root.startNextBrightnessCommand);
      }
    }

    function runInputCommand(command) {
      if (!Array.isArray(command) || command.length === 0) return;
      var queue = root.inputCommandQueue.slice();
      queue.push(command);
      root.inputCommandQueue = queue;
      root.startNextInputCommand();
    }

    function startNextInputCommand() {
      if (inputActionProcess.running || root.inputCommandQueue.length === 0) return;
      var queue = root.inputCommandQueue.slice();
      inputActionProcess.command = queue.shift();
      root.inputCommandQueue = queue;
      inputActionProcess.running = true;
    }

    function changeBrightness(value) {
      var command = ["brightnessctl"];
      var device = root.config.hardware?.brightnessDevice ?? "";
      if (device) command.push("--device", device);
      command.push("set", value);
      var queue = root.brightnessCommandQueue.slice();
      queue.push(command);
      root.brightnessCommandQueue = queue;
      root.startNextBrightnessCommand();
    }

    function startNextBrightnessCommand() {
      if (brightnessActionProcess.running || root.brightnessCommandQueue.length === 0) return;
      var queue = root.brightnessCommandQueue.slice();
      brightnessActionProcess.command = queue.shift();
      root.brightnessCommandQueue = queue;
      root.brightnessCommandError = "";
      brightnessActionProcess.running = true;
    }

    function setBrightnessPercent(value) {
      root.changeBrightness(Math.round(value) + "%");
    }

    function runSystemAction(action) {
      var compositorExit = Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        ? ["hyprctl", "dispatch", "'hl.dsp.exit()'"]
        //? ["hyprctl", "dispatch", "exit"]
        : ["niri", "msg", "action", "quit"];
      var commands = {
        "poweroff": ["systemctl", "poweroff"],
        "restart": ["systemctl", "reboot"],
        "lock": ["hyprlock"],
        "logout": ["loginctl", "terminate-session", Quickshell.env("XDG_SESSION_ID")],
        "exit-compositor": compositorExit,
        "exit-niri": compositorExit
      };
      var command = commands[action];
      if (!command) {
        reloadToast.showToast("SYSTEM // UNKNOWN ACTION", true);
        return;
      }
      if (systemActionProcess.running) {
        return;
      }
      systemActionProcess.command = command;
      systemActionProcess.running = true;
    }

    function launchDefaultApp(app) {
      var command = root.defaultApps[app];
      if (!Array.isArray(command) || command.length === 0) {
        reloadToast.showToast("APP // NOT CONFIGURED: " + app.toUpperCase(), true);
        return;
      }
      closeTransientWindows();
      Quickshell.execDetached(command);
      defaultAppProcess.running = true;
    }

    function setDefaultApp(app, commandJson) {
      var command;
      try {
        command = JSON.parse(commandJson);
      } catch (e) {
        reloadToast.showToast("APP // INVALID COMMAND", true);
        return;
      }
      if (!Array.isArray(command) || command.length === 0
              || command.some(function(part) { return typeof part !== "string" || part.length === 0; })) {
        reloadToast.showToast("APP // INVALID COMMAND", true);
        return;
      }
      var cfg = root.config;
      cfg.defaultApps = cfg.defaultApps ?? {};
      cfg.defaultApps[app] = command;
      root.saveConfig(cfg);
    }

    function resetDefaultApp(app) {
      var cfg = root.config;
      cfg.defaultApps = cfg.defaultApps ?? {};
      var defaults = root.defaultConfig.defaultApps;
      if (!defaults[app]) {
        reloadToast.showToast("APP // UNKNOWN DEFAULT: " + app.toUpperCase(), true);
        return;
      }
      cfg.defaultApps[app] = defaults[app];
      root.saveConfig(cfg);
    }

    IpcHandler {
      target: "wallpaper"

      function set(path: string) {
        root.setWallpaper(path);
      }

      function clear() {
        root.clearWallpaper();
      }
    }

    function setWallpaper(path) {
      var cfg = Object.assign({}, root.config);
      cfg.desktop = Object.assign({}, root.config.desktop ?? {});
      cfg.desktop.wallpaper = path;
      root.saveConfig(cfg, true);
    }

    function showErrorToast(message) {
      reloadToast.showToast(message, true);
    }

    function clearWallpaper() {
      root.setWallpaper("");
    }
    IpcHandler {
      target: "clipboard"

      function copy(text: string): void {
        Quickshell.execDetached(["wl-copy", text]);
      }
    }

    BackgroundManager {
      wallpaperPath: root.config.desktop?.wallpaper ?? ""
    }

    ReloadToast {
      id: reloadToast
      position: root.config.desktop?.toastPosition ?? "bottom-center"
    }

    BrightnessMonitor {
      toast: reloadToast
    }

    TopBar {
      id: topbar
      toast: reloadToast
      onControlCenterToggled: {
        topbar.closePopups();
        root.controlCenterOpen = !root.controlCenterOpen;
      }
      onPopupOpened: root.controlCenterOpen = false
      onSettingsToggled: root.settingsOpen = !root.settingsOpen
    }

    LazyLoader {
      active: topbar.audioModule?.popupOpen ?? false
      AudioPopup {
        audio: topbar.audioModule
        toast: reloadToast
      }
    }

    LazyLoader {
      active: topbar.batteryModule?.popupOpen ?? false
      BatteryPopup {
        battery: topbar.batteryModule
        toast: reloadToast
      }
    }

    LazyLoader {
      active: topbar.wifiModule?.popupOpen ?? false
      WifiPopup {
        wifi: topbar.wifiModule
      }
    }

    LazyLoader {
      active: root.controlCenterOpen
      ControlCenterPopup {
        topbar: topbar
        visible: true
        onCloseRequested: root.controlCenterOpen = false
        onOpenSettingsRequested: {
          root.controlCenterOpen = false;
          root.settingsOpen = true;
        }
      }
    }

    LazyLoader {
      active: root.launcherOpen
      AppLauncher {
        visible: true
        onCloseRequested: root.launcherOpen = false
      }
    }

    LazyLoader {
      active: root.settingsOpen
      SettingsWindow {
        visible: true
        onCloseRequested: root.settingsOpen = false
      }
    }

    LazyLoader {
      active: root.powerMenuOpen
      PowerMenu {
        id: powerMenu
        Component.onCompleted: if (typeof open === "function") open()
        onVisibleChanged: if (!visible) root.powerMenuOpen = false
      }
    }

    WallpaperPicker {
      visible: root.wallpaperPickerOpen
      onCloseRequested: root.wallpaperPickerOpen = false
    }

    LazyLoader {
      active: WifiController.connectModalOpen ?? false
      WifiConnectPopup { }
    }

    LazyLoader {
      active: BluetoothController.popupOpen ?? false
      BluetoothPopup { }
    }
}
