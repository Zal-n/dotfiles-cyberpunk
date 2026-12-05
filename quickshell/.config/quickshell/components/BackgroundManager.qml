import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: bgWindow
    property string wallpaperPath: root.config.desktop?.wallpaper ?? ""

    // 1. Place strictly in the Wayland background layer
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "quickshell-background"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // 2. Prevent Niri from treating it like a window/bar that reserves screen space
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: Theme.bg

    // Fallback Cyberpunk Grid Pattern
    Canvas {
        anchors.fill: parent
        visible: bgWindow.wallpaperPath === ""
        onPaint: {
            var ctx = getContext("2d");
            ctx.strokeStyle = "#121520";
            ctx.lineWidth = 1;
            var step = 40;
            for (var x = 0; x < width; x += step) {
                ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, height); ctx.stroke();
            }
            for (var y = 0; y < height; y += step) {
                ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(width, y); ctx.stroke();
            }
        }
    }

    // Wallpaper display
    Image {
        anchors.fill: parent
        source: bgWindow.pathToUrl(bgWindow.wallpaperPath)
        fillMode: Image.PreserveAspectCrop
        visible: bgWindow.wallpaperPath !== ""
        asynchronous: true
    }

    function pathToUrl(path) {
        if (path === "" || path.indexOf("file://") === 0 || path.indexOf("://") !== -1) {
            return path;
        }
        if (path.startsWith("/")) {
            return "file://" + path.split("/").map(encodeURIComponent).join("/");
        }
        return path;
    }
}
