import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "../.."

Item {
    id: audio
    property var topbar
    property var moduleConfig: ({})
    readonly property var preset: topbar ? topbar.modulePreset(moduleConfig) : ({})
    property bool suppressNextToast: false
    property bool hasInitialState: false
    property bool popupOpen: false
    readonly property string popupKey: "audio"
    readonly property string sinkName: moduleConfig.sink ?? "@DEFAULT_AUDIO_SINK@"

    readonly property PwNode targetSink: {
        if (sinkName === "@DEFAULT_AUDIO_SINK@" || sinkName === "") {
            return Pipewire.defaultAudioSink;
        }
        var nodes = Pipewire.nodes.values;
        for (var i = 0; i < nodes.length; i++) {
            if (nodes[i].isSink && (nodes[i].name === sinkName || String(nodes[i].id) === sinkName)) {
                return nodes[i];
            }
        }
        return Pipewire.defaultAudioSink;
    }

    PwObjectTracker {
        objects: audio.targetSink ? [audio.targetSink] : []
    }

    readonly property bool ready: targetSink !== null && targetSink.ready && targetSink.audio !== null
    readonly property real volume: ready ? targetSink.audio.volume : -1
    readonly property bool muted: ready ? targetSink.audio.muted : false

    width: audioContent.implicitWidth
    height: audioContent.implicitHeight

    function notifyChange() {
        if (!ready) return;
        if (!hasInitialState) {
            hasInitialState = true;
            return;
        }
        if (suppressNextToast) {
            suppressNextToast = false;
            return;
        }
        if (topbar && topbar.toast) {
            topbar.toast.showToast(
                muted ? "AUDIO // MUTED" : "AUDIO // " + Math.round(volume * 100) + "%",
                false
            );
        }
    }

    onTargetSinkChanged: {
        hasInitialState = false;
        if (ready) hasInitialState = true;
    }

    Connections {
        target: audio.targetSink?.audio ?? null
        function onVolumeChanged() { audio.notifyChange(); }
        function onMutedChanged() { audio.notifyChange(); }
    }

    Row {
        id: audioContent
        spacing: 4

        Text {
            visible: (audio.preset.style ?? "icon") === "icon"
            text: audio.muted
                ? (audio.preset.mutedIcon ?? "磨")
                : audio.volume < 0
                ? (audio.preset.unknownIcon ?? "弊")
                : audio.volume === 0
                ? (audio.preset.mutedIcon ?? "磨")
                : audio.volume < 0.34
                ? (audio.preset.lowIcon ?? "柄")
                : audio.volume < 0.67
                ? (audio.preset.mediumIcon ?? "摩")
                : (audio.preset.highIcon ?? "弊")
            color: audio.muted ? Theme.cyan : Theme.yellow
            font.family: Theme.fontFamily
            font.pixelSize: audio.preset.fontSize ?? 16
        }

        Item {
            visible: audio.preset.style === "bars"
            width: (audio.preset.barCount ?? 5) * (audio.preset.barWidth ?? 3)
                + ((audio.preset.barCount ?? 5) - 1) * (audio.preset.barSpacing ?? 2)
            height: audio.preset.barHeight ?? 18

            Row {
                anchors.bottom: parent.bottom
                spacing: audio.preset.barSpacing ?? 2

                Repeater {
                    model: audio.preset.barCount ?? 5
                    delegate: Rectangle {
                        property int barIndex: index
                        width: audio.preset.barWidth ?? 3
                        height: Math.max(3, (audio.preset.barHeight ?? 18) * (barIndex + 1) / (audio.preset.barCount ?? 5))
                        anchors.bottom: parent.bottom
                        color: audio.muted
                            ? Theme.yellow
                            : audio.volume >= 0 && barIndex < Math.ceil(audio.volume * (audio.preset.barCount ?? 5))
                            ? Theme.magenta
                            : Theme.surface
                        border.color: audio.muted ? Theme.yellow : Theme.magenta
                        border.width: 1
                    }
                }
            }
        }

        Text {
            visible: audio.preset.showPercentage === true
            text: audio.volume >= 0 ? Math.round(audio.volume * 100) + "%" : "??%"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: audio.preset.fontSize ?? 13
        }
    }

    MouseArea {
        anchors.fill: audioContent
        cursorShape: Qt.PointingHandCursor
        onClicked: audio.topbar.togglePopup(audio)
    }
}
