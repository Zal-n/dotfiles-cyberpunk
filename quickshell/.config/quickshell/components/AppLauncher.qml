import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import ".."

PanelWindow {
    id: launcher
    signal closeRequested()

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-launcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    anchors { top: true; bottom: true; left: true; right: true }
    color: "#cc0a0b10"

    property int selectedIndex: 0

    // Clicking outside the 600x450 frame closes the launcher
    MouseArea {
        anchors.fill: parent
        onClicked: launcher.closeRequested()
    }

    // Main Angled Cyberpunk Frame
    Item {
        id: mainFrame
        anchors.centerIn: parent
        implicitWidth: 600
        implicitHeight: 450

        // Prevent clicks inside the frame from dismissing the overlay
        MouseArea { anchors.fill: parent }

        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                var cut = 30;
                ctx.clearRect(0, 0, width, height);
                ctx.beginPath();

                ctx.moveTo(0, 0);
                ctx.lineTo(width, 0);
                ctx.lineTo(width, height);
                ctx.lineTo(cut, height);
                ctx.lineTo(0, height - cut);

                ctx.closePath();

                ctx.fillStyle = Theme.bg;
                ctx.fill();
                ctx.lineWidth = 2;
                ctx.strokeStyle = Theme.cyan;
                ctx.stroke();
            }
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 15

            // Angled Magenta Input Box
            Item {
                Layout.fillWidth: true
                implicitHeight: 45

                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        var ctx = getContext("2d");
                        var cut = Theme.cornerCutSizeSmall ?? 10;
                        ctx.clearRect(0, 0, width, height);
                        ctx.beginPath();

                        ctx.moveTo(0, 0);
                        ctx.lineTo(width, 0);
                        ctx.lineTo(width, height);
                        ctx.lineTo(cut, height);
                        ctx.lineTo(0, height - cut);

                        ctx.closePath();

                        ctx.fillStyle = Theme.surface;
                        ctx.fill();
                        ctx.lineWidth = 2;
                        ctx.strokeStyle = Theme.magenta;
                        ctx.stroke();
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    spacing: 10

                    Text {
                        text: "EXEC //"
                        color: Theme.yellow
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.bold: true
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        color: Theme.cyan
                        selectionColor: Theme.magenta
                        selectedTextColor: Theme.bg
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        focus: launcher.visible
                        clip: true

                        onTextChanged: launcher.filterModel(text)
                        onAccepted: {
                            if (filteredList.count > 0) {
                                launcher.launchApp(filteredList.get(launcher.selectedIndex));
                            } else if (text.trim().length > 0) {
                                launcherProc.command = ["sh", "-c", text.trim() + " &"];
                                launcherProc.running = true;
                                launcher.closeRequested();
                            }
                        }

                        Keys.onDownPressed: {
                            if (filteredList.count > 0) {
                                launcher.selectedIndex = (launcher.selectedIndex + 1) % filteredList.count;
                                appList.positionViewAtIndex(launcher.selectedIndex, ListView.Contain);
                            }
                        }
                        Keys.onUpPressed: {
                            if (filteredList.count > 0) {
                                launcher.selectedIndex = (launcher.selectedIndex - 1 + filteredList.count) % filteredList.count;
                                appList.positionViewAtIndex(launcher.selectedIndex, ListView.Contain);
                            }
                        }
                        Keys.onEscapePressed: launcher.closeRequested()
                    }
                }
            }

            // Dynamic Desktop Application List
            ListView {
                id: appList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 2
                model: filteredList

                delegate: Rectangle {
                    width: appList.width
                    height: 38
                    property bool isSelected: index === launcher.selectedIndex || itemArea.containsMouse

                    color: isSelected ? Theme.surfaceAccent : "transparent"
                    border.width: isSelected ? 1 : 0
                    border.color: isSelected ? Theme.cyan : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 10

                        Image {
                            source: model.icon ? Quickshell.iconPath(model.icon, true) : ""
                            sourceSize: Qt.size(20, 20)
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            visible: status === Image.Ready
                        }

                        Text {
                            text: model.name
                            color: isSelected ? Theme.cyan : Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                            font.bold: true
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: model.exec
                            color: Theme.fgDim
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                            elide: Text.ElideRight
                            Layout.maximumWidth: 220
                        }
                    }

                    MouseArea {
                        id: itemArea
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: launcher.selectedIndex = index
                        onClicked: launcher.launchApp(model)
                    }
                }
            }
        }
    }

    ListModel { id: fullList }
    ListModel { id: filteredList }
    Process { id: launcherProc }

    function launchApp(app) {
        if (app.desktopEntry) {
            app.desktopEntry.execute();
        } else if (app.exec) {
            launcherProc.command = ["sh", "-c", app.exec + " &"];
            launcherProc.running = true;
        }
        launcher.closeRequested();
    }

    function reloadDesktopEntries() {
        fullList.clear();
        var entries = DesktopEntries.applications.values;
        var sorted = [];

        for (var i = 0; i < entries.length; i++) {
            var entry = entries[i];
            if (!entry.noDisplay) {
                sorted.push({
                    name: entry.name,
                    exec: entry.execString || "",
                    icon: entry.icon || "",
                    desktopEntry: entry
                });
            }
        }

        sorted.sort((a, b) => a.name.localeCompare(b.name));

        for (var j = 0; j < sorted.length; j++) {
            fullList.append(sorted[j]);
        }
        filterModel(searchInput.text);
    }

    function filterModel(query) {
        filteredList.clear();
        selectedIndex = 0;
        var q = query.toLowerCase().trim();

        for (var i = 0; i < fullList.count; i++) {
            var item = fullList.get(i);
            if (q === "" || item.name.toLowerCase().indexOf(q) !== -1 || item.exec.toLowerCase().indexOf(q) !== -1) {
                filteredList.append(item);
            }
        }
    }

    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { launcher.reloadDesktopEntries(); }
    }

    onVisibleChanged: {
        if (visible) {
            searchInput.text = "";
            selectedIndex = 0;
            searchInput.forceActiveFocus();
        }
    }

    Component.onCompleted: reloadDesktopEntries()
}
