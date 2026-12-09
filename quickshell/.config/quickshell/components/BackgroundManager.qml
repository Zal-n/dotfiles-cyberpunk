import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: bgWindow
    property string wallpaperPath: root.config.desktop?.wallpaper ?? ""
    property string displayedWallpaperPath: ""
    property string pendingWallpaperPath: ""
    property bool initialized: false
    property bool waitingForWallpaper: false
    property bool initialWallpaperLoad: false
    property int activeWallpaperIndex: 0
    property int wallpaperRequestGeneration: 0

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
        visible: bgWindow.displayedWallpaperPath === ""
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
        id: wallpaperImageA
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        visible: bgWindow.displayedWallpaperPath !== "" && bgWindow.activeWallpaperIndex === 0
        asynchronous: true
        onStatusChanged: bgWindow.handleWallpaperStatus(0)
    }

    Image {
        id: wallpaperImageB
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: bgWindow.displayedWallpaperPath !== "" && bgWindow.activeWallpaperIndex === 1
        onStatusChanged: bgWindow.handleWallpaperStatus(1)
    }

    Rectangle {
        id: fadeOverlay
        anchors.fill: parent
        color: Theme.bg
        opacity: 0
        z: 1
    }

    SequentialAnimation {
        id: wallpaperTransition

        NumberAnimation {
            target: fadeOverlay
            property: "opacity"
            to: 1
            duration: 180
            easing.type: Easing.OutCubic
        }

        ScriptAction {
            script: bgWindow.swapWallpaper()
        }

        NumberAnimation {
            target: fadeOverlay
            property: "opacity"
            to: 0
            duration: 320
            easing.type: Easing.OutCubic
        }
    }

    Timer {
        id: wallpaperLoadTimeout
        interval: 10000
        onTriggered: bgWindow.rejectWallpaper()
    }

    onWallpaperPathChanged: {
        if (initialized) {
            wallpaperTransition.stop();
            fadeOverlay.opacity = 0;
            wallpaperLoadTimeout.stop();
            waitingForWallpaper = false;
            initialWallpaperLoad = false;
            wallpaperRequestGeneration++;
            pendingWallpaperPath = wallpaperPath;
            if (pathToUrl(pendingWallpaperPath) === pathToUrl(displayedWallpaperPath)) {
                pendingWallpaperPath = "";
                return;
            }
            if (!pendingWallpaperPath) {
                wallpaperTransition.restart();
                return;
            }

            waitingForWallpaper = true;
            wallpaperLoadTimeout.restart();
            const generation = wallpaperRequestGeneration;
            const targetIndex = 1 - activeWallpaperIndex;
            wallpaperImageAt(targetIndex).source = "";
            Qt.callLater(function() {
                if (generation !== wallpaperRequestGeneration || !waitingForWallpaper) return;
                wallpaperImageAt(targetIndex).source = pathToUrl(pendingWallpaperPath);
            });
        }
    }

    Component.onCompleted: {
        initialized = true;
        if (wallpaperPath !== "") {
            pendingWallpaperPath = wallpaperPath;
            initialWallpaperLoad = true;
            waitingForWallpaper = true;
            wallpaperLoadTimeout.restart();
            wallpaperImageA.source = pathToUrl(wallpaperPath);
        }
    }

    function swapWallpaper() {
        if (pendingWallpaperPath !== "") {
            activeWallpaperIndex = 1 - activeWallpaperIndex;
        }
        displayedWallpaperPath = pendingWallpaperPath;
        pendingWallpaperPath = "";
    }

    function rejectWallpaper() {
        if (!waitingForWallpaper) return;
        waitingForWallpaper = false;
        initialWallpaperLoad = false;
        wallpaperLoadTimeout.stop();
        pendingWallpaperPath = "";
        root.showErrorToast("WALLPAPER // LOAD FAILED");
        if (root.config.desktop?.wallpaper !== displayedWallpaperPath) {
            root.setWallpaper(displayedWallpaperPath);
        }
    }

    function wallpaperImageAt(index) {
        return index === 0 ? wallpaperImageA : wallpaperImageB;
    }

    function handleWallpaperStatus(index) {
        if (!waitingForWallpaper) return;
        if (initialWallpaperLoad) {
            if (index !== activeWallpaperIndex) return;
        } else if (index !== 1 - activeWallpaperIndex) {
            return;
        }
        var image = wallpaperImageAt(index);
        if (image.status === Image.Ready) {
            waitingForWallpaper = false;
            wallpaperLoadTimeout.stop();
            if (initialWallpaperLoad) {
                initialWallpaperLoad = false;
                displayedWallpaperPath = pendingWallpaperPath;
                pendingWallpaperPath = "";
            } else {
                wallpaperTransition.restart();
            }
        } else if (image.status === Image.Error) {
            rejectWallpaper();
        }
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
