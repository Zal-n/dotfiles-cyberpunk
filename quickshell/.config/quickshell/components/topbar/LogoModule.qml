import QtQuick
import Quickshell
import "../.."

Text {
    property var topbar
    property var moduleConfig: ({})
    readonly property var preset: topbar ? topbar.modulePreset(moduleConfig) : ({})
    readonly property string compositorName: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE")
        ? "HYPR"
        : "NIRI"

    visible: moduleConfig.visible !== false
    text: (preset.text ?? "").replace("{compositor}", compositorName)
    color: Theme.cyan
    font.family: Theme.fontFamily
    font.bold: true
    font.pixelSize: preset.fontSize ?? 13
}
