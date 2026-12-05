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
    readonly property string currentWallpaper: root.config.desktop?.wallpaper ?? ""
    readonly property string wallpaperDirectory: root.config.desktop?.wallpaperDirectory ?? ""

    ListModel {
        id: wallpaperModel
    }

    Process {
        id: wallpaperProcess
        stdout: StdioCollector {
            onStreamFinished: picker.populateWallpapers(text)
        }
        onExited: function(exitCode) {
            if (exitCode !== 0) {
                picker.scanError = "WALLPAPERS // SCAN FAILED";
                root.showErrorToast(picker.scanError);
            }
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
        focus: true

        Keys.onEscapePressed: picker.closeRequested()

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
                    text: picker.scanDirectory()
                    color: Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    elide: Text.ElideLeft
                    Layout.maximumWidth: 360
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                color: Theme.surfaceAccent
            }

            GridView {
                id: wallpaperGrid
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                cellWidth: 176
                cellHeight: 130
                model: wallpaperModel

                delegate: Rectangle {
                    required property string path
                    width: wallpaperGrid.cellWidth - 8
                    height: wallpaperGrid.cellHeight - 8
                    color: path === picker.currentWallpaper ? Theme.surfaceAccent : Theme.surface
                    border.width: path === picker.currentWallpaper ? 2 : 1
                    border.color: path === picker.currentWallpaper ? Theme.magenta : Theme.surfaceAccent

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 5
                        spacing: 4

                        Image {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            source: picker.pathToUrl(path)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                        }

                        Text {
                            Layout.fillWidth: true
                            text: picker.fileName(path)
                            color: path === picker.currentWallpaper ? Theme.cyan : Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 9
                            elide: Text.ElideMiddle
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.setWallpaper(path);
                            picker.closeRequested();
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: wallpaperModel.count === 0
                    text: picker.scanError || "NO WALLPAPERS FOUND"
                    color: Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
            }

            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: picker.currentWallpaper ? picker.fileName(picker.currentWallpaper) : "NO WALLPAPER SET"
                    color: Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    elide: Text.ElideMiddle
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
                        text: "CLEAR WALLPAPER"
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

    function scanDirectory() {
        if (wallpaperDirectory.length > 0) {
            return expandHome(wallpaperDirectory);
        }

        var current = currentWallpaper;
        if (current.indexOf("file://") === 0) {
            current = decodeURIComponent(current.slice(7));
        }
        var separator = current.lastIndexOf("/");
        if (separator > 0) {
            return current.slice(0, separator);
        }
        return Quickshell.env("HOME") + "/Pictures";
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

    function populateWallpapers(output) {
        wallpaperModel.clear();
        scanError = "";
        var paths = output.split(/\r?\n/).filter(function(path) {
            return path.length > 0;
        });
        paths.sort(function(left, right) {
            return left.localeCompare(right, undefined, { numeric: true, sensitivity: "base" });
        });
        for (var i = 0; i < paths.length; i++) {
            wallpaperModel.append({ path: paths[i] });
        }
    }

    function loadWallpapers() {
        var directory = scanDirectory();
        if (wallpaperProcess.running) return;
        scanError = "";
        wallpaperProcess.command = [
            "find", directory, "-maxdepth", "1", "-type", "f",
            "(", "-iname", "*.png", "-o", "-iname", "*.jpg", "-o",
            "-iname", "*.jpeg", "-o", "-iname", "*.webp", "-o",
            "-iname", "*.bmp", "-o", "-iname", "*.gif", "-o",
            "-iname", "*.avif", ")"
        ];
        wallpaperProcess.running = true;
    }

    Component.onCompleted: Qt.callLater(function() {
        frame.forceActiveFocus();
        picker.loadWallpapers();
    })
}
