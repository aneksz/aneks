// cards/DeviceIcon.qml
// Icon for an audio output, same rules as bar2 (VolumeModule.qml / Volume.qml):
// AirPods glyph, the HomePod mini and Apple TV pictures (tinted), headphones
// for Bluetooth and the analog jack, a speaker for everything else.
import QtQuick
import Qt5Compat.GraphicalEffects

Item {
    id: root
    property var theme
    property var node                    // PwNode
    property color tint: theme.fg
    property int size: 20

    readonly property string name: String(node ? node.name || "" : "").toLowerCase()
    readonly property string desc: String(node ? node.description || "" : "").toLowerCase()

    // "appletv", "homepod", or a Nerd Font glyph
    readonly property string kind: {
        if (desc.includes("living room") || desc.includes("apple tv") || name.includes("living-room")
                || name.includes("living_room") || name.includes("appletv") || name.includes("apple-tv"))
            return "appletv";
        if (name.startsWith("bluez_output.") || name.includes("airpods") || desc.includes("airpods"))
            return "󱡏";                                   // AirPods
        if (name.startsWith("bluez_") || name.includes("bluetooth") || desc.includes("bluetooth"))
            return "󰋋";                                   // other Bluetooth headphones
        if (name.startsWith("raop_sink.") || name.includes("homepod") || desc.includes("homepod")
                || name === "study_combined" || desc === "study" || desc === "study (2)" || desc.includes("study (combined)"))
            return "homepod";
        if (name.startsWith("alsa_output.") && !name.includes("hdmi") && !desc.includes("hdmi"))
            return "󰋋";                                   // headphones / line out on the jack
        return "󰕾";                                       // speaker (HDMI and the rest)
    }

    implicitWidth: size
    implicitHeight: size

    Text {
        anchors.centerIn: parent
        visible: root.kind !== "homepod" && root.kind !== "appletv"
        text: root.kind
        color: root.tint
        font { family: root.theme.iconFont || root.theme.font; pixelSize: root.size }
    }

    Image {
        id: pic
        anchors.centerIn: parent
        width: root.kind === "appletv" ? root.size * 1.35 : root.size
        height: width
        visible: false
        source: root.kind === "appletv" ? Qt.resolvedUrl("../assets/appletv-logo.svg")
              : root.kind === "homepod" ? Qt.resolvedUrl("../assets/homepod-mini.svg") : ""
        sourceSize: Qt.size(width * 2, height * 2)
        fillMode: Image.PreserveAspectFit
    }
    ColorOverlay {
        anchors.fill: pic
        visible: root.kind === "homepod" || root.kind === "appletv"
        source: pic
        color: root.tint
    }
}
