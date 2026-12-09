import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import ".."

PanelWindow {
    id: picker
    signal closeRequested()

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-wallpaper-picker"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "#cc0a0b10"

    property string scanError: ""
    property string currentDirectory: ""
    property string preferredSelectionPath: ""
    property string activeScanDirectory: ""
    property string scanOutputText: ""
    property bool scanProcessExited: true
    property bool scanOutputFinished: true
    property int scanExitCode: 0
    readonly property string currentWallpaper: root.config.desktop?.wallpaper ?? ""
    readonly property string wallpaperDirectory: root.config.desktop?.wallpaperDirectory ?? ""

    ListModel {
        id: wallpaperModel
    }

    Process {
        id: wallpaperProcess
        stdout: StdioCollector {
            onStreamFinished: {
                picker.scanOutputText = text;
                picker.scanOutputFinished = true;
                picker.finishWallpaperScan();
            }
        }
        onExited: function(exitCode) {
            picker.scanExitCode = exitCode;
            picker.scanProcessExited = true;
            picker.finishWallpaperScan();
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: picker.closeRequested()
    }

    Rectangle {
        id: frame
        anchors.centerIn: parent
        width: Math.min(parent.width - 48, 760)
        height: Math.min(parent.height - 48, 560)
        color: Theme.bg
        border.color: Theme.cyan
        border.width: 2

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: "WALLPAPER // SELECT"
                    color: Theme.yellow
                    font.family: Theme.fontFamily
                    font.bold: true
                    font.pixelSize: 14
                }

                Item { Layout.fillWidth: true }

                Text {
                    text: picker.currentDirectory
                    color: Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    elide: Text.ElideLeft
                    Layout.maximumWidth: 360
                    Layout.fillWidth: true
                }

                Rectangle {
                    implicitWidth: 48
                    implicitHeight: 28
                    color: Theme.surface
                    border.color: Theme.surfaceAccent

                    Text {
                        anchors.centerIn: parent
                        text: "UP"
                        color: Theme.yellow
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.bold: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: picker.currentDirectory !== "/"
                        onClicked: picker.goUp()
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.surfaceAccent
            }

            ListView {
                id: wallpaperCarousel
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                orientation: ListView.Horizontal
                spacing: 14
                leftMargin: Math.max(0, (width - 248) / 2)
                rightMargin: leftMargin
                snapMode: ListView.SnapToItem
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: leftMargin
                preferredHighlightEnd: width - rightMargin
                model: wallpaperModel

                delegate: Item {
                    required property int index
                    required property string path
                    required property string name
                    required property string kind
                    readonly property bool selected: index === wallpaperCarousel.currentIndex

                    width: 234
                    height: wallpaperCarousel.height
                    scale: selected ? 1 : 0.9
                    opacity: selected ? 1 : 0.62
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    Behavior on opacity { NumberAnimation { duration: 180 } }

                    Rectangle {
                        anchors.fill: parent
                        color: selected ? Theme.surfaceAccent : Theme.surface
                        border.width: selected ? 2 : 1
                        border.color: selected ? Theme.cyan
                            : kind === "directory" ? Theme.yellow : Theme.surfaceAccent

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: kind === "image"

                                Image {
                                    id: wallpaperPreview
                                    anchors.fill: parent
                                    source: kind === "image" ? picker.pathToUrl(path) : ""
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    cache: true
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: wallpaperPreview.status === Image.Error
                                    text: "PREVIEW UNAVAILABLE"
                                    color: Theme.fgDim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 9
                                }
                            }

                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                visible: kind === "directory"

                                Text {
                                    anchors.centerIn: parent
                                    text: name
                                    color: Theme.yellow
                                    font.family: Theme.fontFamily
                                    font.bold: true
                                    font.pixelSize: 18
                                    wrapMode: Text.Wrap
                                    horizontalAlignment: Text.AlignHCenter
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: name
                                visible: kind === "image"
                                color: selected ? Theme.cyan : Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.bold: true
                                elide: Text.ElideMiddle
                            }

                            Text {
                                Layout.fillWidth: true
                                text: kind === "directory" ? "ENTER TO BROWSE" : "ENTER TO APPLY"
                                color: kind === "directory" ? Theme.yellow : Theme.fgDim
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: picker.activateEntry(index)
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: wallpaperModel.count === 0
                    text: picker.scanError || "NO FOLDERS OR WALLPAPERS FOUND"
                    color: Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: wallpaperModel.count > 0
                        ? (wallpaperCarousel.currentIndex + 1) + " / " + wallpaperModel.count
                        : "NO ENTRIES"
                    color: Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    Layout.fillWidth: true
                }

                Rectangle {
                    implicitWidth: 118
                    implicitHeight: 32
                    color: Theme.surface
                    border.color: Theme.magenta
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: "CLEAR"
                        color: Theme.magenta
                        font.family: Theme.fontFamily
                        font.pixelSize: 9
                        font.bold: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            root.clearWallpaper();
                            picker.closeRequested();
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 76
                    implicitHeight: 32
                    color: Theme.cyan

                    Text {
                        anchors.centerIn: parent
                        text: "CLOSE"
                        color: Theme.bg
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.bold: true
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: picker.closeRequested()
                    }
                }
            }
        }
    }

    Item {
        id: keyboardFocus
        anchors.fill: parent
        focus: true

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                picker.closeRequested();
                event.accepted = true;
            } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
                if (wallpaperModel.count > 0) {
                    var step = event.key === Qt.Key_Right ? 1 : -1;
                    var next = wallpaperCarousel.currentIndex + step;
                    if (next < 0) next = wallpaperModel.count - 1;
                    if (next >= wallpaperModel.count) next = 0;
                    wallpaperCarousel.currentIndex = next;
                    wallpaperCarousel.positionViewAtIndex(next, ListView.Center);
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                var entry = wallpaperModel.count > 0
                    ? wallpaperModel.get(wallpaperCarousel.currentIndex)
                    : null;
                if (entry && entry.kind === "directory") {
                    picker.activateEntry(wallpaperCarousel.currentIndex);
                }
                event.accepted = true;
            } else if (event.key === Qt.Key_Backspace || event.key === Qt.Key_Up) {
                picker.goUp();
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                picker.activateEntry(wallpaperCarousel.currentIndex);
                event.accepted = true;
            }
        }
    }

    function scanDirectory() {
        if (wallpaperDirectory.length > 0) {
            return expandHome(wallpaperDirectory);
        }

        var parent = parentDirectory(normalizedPath(currentWallpaper));
        if (parent) return parent;
        return Quickshell.env("HOME") + "/Pictures";
    }

    function goUp() {
        var directory = currentDirectory;
        if (!directory || directory === "/") return;
        preferredSelectionPath = directory;
        while (directory.length > 1 && directory.endsWith("/")) {
            directory = directory.slice(0, -1);
        }
        var separator = directory.lastIndexOf("/");
        currentDirectory = separator <= 0 ? "/" : directory.slice(0, separator);
        loadWallpapers();
    }

    function activateEntry(index) {
        if (index < 0 || index >= wallpaperModel.count) return;
        var entry = wallpaperModel.get(index);
        if (entry.kind === "directory") {
            preferredSelectionPath = "";
            currentDirectory = entry.path;
            loadWallpapers();
            return;
        }
        wallpaperCarousel.currentIndex = index;
        wallpaperCarousel.positionViewAtIndex(index, ListView.Center);
        root.setWallpaper(entry.path);
    }

    function expandHome(path) {
        var home = Quickshell.env("HOME");
        if (path === "~") return home;
        if (path.indexOf("~/") === 0) return home + path.slice(1);
        return path;
    }

    function pathToUrl(path) {
        return "file://" + path.split("/").map(encodeURIComponent).join("/");
    }

    function fileName(path) {
        return path.substring(path.lastIndexOf("/") + 1);
    }

    function normalizedPath(path) {
        return path.indexOf("file://") === 0
            ? decodeURIComponent(path.slice(7))
            : path;
    }

    function parentDirectory(path) {
        var separator = path.lastIndexOf("/");
        if (separator < 0) return "";
        return separator === 0 ? "/" : path.slice(0, separator);
    }

    function pathIsInside(directory, path) {
        while (directory.length > 1 && directory.endsWith("/")) {
            directory = directory.slice(0, -1);
        }
        return directory === "/"
            ? path.startsWith("/")
            : path === directory || path.startsWith(directory + "/");
    }

    function populateWallpapers(output) {
        wallpaperModel.clear();
        scanError = "";
        var selectedWallpaper = normalizedPath(currentWallpaper);
        var selectedIndex = -1;
        var entries = output.split(/\r?\n/).filter(function(line) {
            return line.length > 2;
        });
        entries.sort(function(left, right) {
            var leftType = left.charAt(0);
            var rightType = right.charAt(0);
            if (leftType !== rightType) return leftType === "D" ? -1 : 1;
            return left.slice(2).localeCompare(right.slice(2), undefined, {
                numeric: true,
                sensitivity: "base"
            });
        });
        for (var i = 0; i < entries.length; i++) {
            var line = entries[i];
            var path = line.slice(2);
            wallpaperModel.append({
                path: path,
                name: picker.fileName(path),
                kind: line.charAt(0) === "D" ? "directory" : "image"
            });
            if (preferredSelectionPath) {
                if (path === preferredSelectionPath) {
                    selectedIndex = wallpaperModel.count - 1;
                }
            } else if (path === selectedWallpaper
                    || (selectedIndex < 0
                        && line.charAt(0) === "D"
                        && selectedWallpaper.startsWith(path + "/"))) {
                selectedIndex = wallpaperModel.count - 1;
            }
        }
        preferredSelectionPath = "";
        if (selectedIndex < 0 && wallpaperModel.count > 0) {
            selectedIndex = 0;
        }
        wallpaperCarousel.currentIndex = wallpaperModel.count > 0 ? selectedIndex : -1;
        if (wallpaperCarousel.currentIndex >= 0) {
            Qt.callLater(function() {
                wallpaperCarousel.positionViewAtIndex(wallpaperCarousel.currentIndex, ListView.Center);
            });
        }
    }

    function loadWallpapers() {
        if (!currentDirectory) {
            currentDirectory = scanDirectory();
        }
        if (wallpaperProcess.running || !scanProcessExited || !scanOutputFinished) return;
        scanError = "";
        activeScanDirectory = currentDirectory;
        scanOutputText = "";
        scanProcessExited = false;
        scanOutputFinished = false;
        wallpaperProcess.command = [
            "find", currentDirectory, "-mindepth", "1", "-maxdepth", "1",
            "(", "-type", "d", "-printf", "D\\t%p\\n", "-o",
            "-type", "f", "(",
            "-iname", "*.png", "-o", "-iname", "*.jpg", "-o",
            "-iname", "*.jpeg", "-o", "-iname", "*.webp", "-o",
            "-iname", "*.bmp", "-o", "-iname", "*.gif",
            ")", "-printf", "I\\t%p\\n", ")"
        ];
        wallpaperProcess.running = true;
    }

    function finishWallpaperScan() {
        if (!scanProcessExited || !scanOutputFinished) return;
        if (scanExitCode !== 0) {
            scanError = "WALLPAPERS // SCAN FAILED";
            root.showErrorToast(scanError);
        } else if (activeScanDirectory === currentDirectory) {
            populateWallpapers(scanOutputText);
        }

        if (activeScanDirectory !== currentDirectory) {
            Qt.callLater(function() {
                picker.loadWallpapers();
            });
        }
    }

    onVisibleChanged: {
        if (visible) {
            Qt.callLater(function() {
                keyboardFocus.forceActiveFocus();
                if (!currentDirectory) currentDirectory = scanDirectory();
                var wallpaper = normalizedPath(currentWallpaper);
                if (wallpaper && !pathIsInside(currentDirectory, wallpaper)) {
                    currentDirectory = parentDirectory(wallpaper);
                }
                picker.loadWallpapers();
            });
        }
    }
}
