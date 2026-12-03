import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import "../.."

Row {
    id: workspaceDisplay
    property var topbar
    property var moduleConfig: ({})
    readonly property var preset: topbar ? topbar.modulePreset(moduleConfig) : ({})
    property var niriWorkspaces: []
    spacing: preset.spacing ?? 6

    readonly property bool isHyprland: Boolean(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE"))
    readonly property bool isNiri: Boolean(Quickshell.env("NIRI_SOCKET"))

    function workspaceIsFocused(workspace) {
        if (!workspace) return false;
        if (isHyprland) {
            return workspace.focused === true;
        }
        return workspace.is_focused === true || workspace.is_focused === "true";
    }

    // --- NIRI STREAM BACKEND ---
    Process {
        id: workspaceProcess
        command: ["niri", "msg", "-j", "workspaces"]
        running: workspaceDisplay.isNiri
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var parsed = JSON.parse(text);
                    if (!Array.isArray(parsed)) {
                        workspaceDisplay.niriWorkspaces = [];
                    } else {
                        parsed.sort(function(left, right) {
                            return Number(left.idx ?? left.id ?? 0) - Number(right.idx ?? right.id ?? 0);
                        });
                        workspaceDisplay.niriWorkspaces = parsed;
                    }
                } catch (e) {
                    workspaceDisplay.niriWorkspaces = [];
                }
            }
        }
    }

    Process {
        id: workspaceEvents
        command: ["niri", "msg", "--json", "event-stream"]
        running: workspaceDisplay.isNiri
        stdout: SplitParser {
            splitMarker: "\n"
            onRead: function(data) {
                var event;
                try {
                    event = JSON.parse(data);
                } catch (e) {
                    return;
                }

                var eventNames = Object.keys(event);
                var workspaceEvent = eventNames.some(function(name) {
                    return name.indexOf("Workspace") !== -1;
                });
                if (workspaceEvent && !workspaceProcess.running) {
                    workspaceProcess.running = true;
                }
            }
        }
        onRunningChanged: {
            if (!running && workspaceDisplay.isNiri) {
                running = true;
            }
        }
    }

    // --- FOCUS ACTION ---
    Process {
        id: focusWorkspaceProcess
        command: []
    }

    function focusWorkspace(workspace) {
        if (!workspace) return;

        if (isHyprland) {
            // Native Quickshell.Hyprland activation (calls dispatch("workspace <id>"))
            if (typeof workspace.activate === "function") {
                workspace.activate();
            } else if (workspace.id !== undefined) {
                Hyprland.dispatch("workspace " + workspace.id);
            }
            return;
        }

        var target = workspace.idx ?? workspace.id;
        if (target === undefined || target === null || focusWorkspaceProcess.running) {
            return;
        }
        focusWorkspaceProcess.command = ["niri", "msg", "action", "focus-workspace", String(target)];
        focusWorkspaceProcess.running = true;
    }

    // --- UI COMPONENTS ---
    Repeater {
        model: workspaceDisplay.isHyprland ? Hyprland.workspaces : workspaceDisplay.niriWorkspaces
        delegate: Loader {
            // Hide special/scratchpad workspaces (negative IDs) on Hyprland
            readonly property bool isSpecial: workspaceDisplay.isHyprland && modelData && modelData.id < 0
            visible: !isSpecial
            active: !isSpecial

            property var workspace: modelData
            property var workspacePreset: workspaceDisplay.topbar
                ? workspaceDisplay.topbar.modulePreset(workspaceDisplay.moduleConfig)
                : ({})
            sourceComponent: {
                switch (workspacePreset.style ?? "dots") {
                case "numbers":
                    return numberWorkspace;
                case "rectangles":
                    return rectangleWorkspace;
                default:
                    return dotWorkspace;
                }
            }
            onLoaded: {
                item.workspace = workspace;
                item.preset = workspacePreset;
            }
        }
    }

    Component {
        id: dotWorkspace
        Rectangle {
            property var workspace: ({})
            property var preset: ({})
            width: preset.size ?? 7
            height: width
            radius: width / 2
            color: workspaceDisplay.workspaceIsFocused(workspace)
                ? workspaceDisplay.topbar.presetColor(preset.activeColor)
                : workspaceDisplay.topbar.presetColor(preset.inactiveColor)

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: workspaceDisplay.focusWorkspace(parent.workspace)
            }
        }
    }

    Component {
        id: rectangleWorkspace
        Rectangle {
            property var workspace: ({})
            property var preset: ({})
            width: preset.width ?? 16
            height: preset.height ?? 5
            color: workspaceDisplay.workspaceIsFocused(workspace)
                ? workspaceDisplay.topbar.presetColor(preset.activeColor)
                : workspaceDisplay.topbar.presetColor(preset.inactiveColor)

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: workspaceDisplay.focusWorkspace(parent.workspace)
            }
        }
    }

    Component {
        id: numberWorkspace
        Text {
            property var workspace: ({})
            property var preset: ({})
            text: workspace ? (workspace.idx ?? workspace.id ?? "?") : "?"
            color: workspaceDisplay.workspaceIsFocused(workspace)
                ? workspaceDisplay.topbar.presetColor(preset.activeColor)
                : workspaceDisplay.topbar.presetColor(preset.inactiveColor)
            font.family: Theme.fontFamily
            font.pixelSize: preset.fontSize ?? 11

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: workspaceDisplay.focusWorkspace(parent.workspace)
            }
        }
    }
}
