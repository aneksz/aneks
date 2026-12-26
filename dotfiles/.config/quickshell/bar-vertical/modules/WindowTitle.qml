// modules/WindowTitle.qml
// The focused window: an app icon over its title, turned on its side.
import QtQuick
import Quickshell.Wayland

Item {
    id: root
    property var theme
    property int maxLength: 170
    property bool horizontal: false

    readonly property var win: ToplevelManager.activeToplevel
    readonly property string appId: win ? (win.appId || "").toLowerCase() : ""
    readonly property string title: win ? (win.title || "") : ""

    // Material Symbols icon for common apps; a generic window otherwise
    readonly property string icon: {
        const a = appId, t = title.toLowerCase();
        if (a.includes("kitty") || a.includes("terminal"))
            return "terminal";
        if (a.includes("firefox") || a.includes("zen") || a.includes("brave") || a.includes("chrom"))
            return "󰈹";
        if (a.includes("codium") || a.includes("code"))
            return "";
        if (a.includes("spotify"))
            return "󰓇";
        if (a.includes("nautilus") || a.includes("files"))
            return "folder";
        if (a.includes("vesktop") || a.includes("discord"))
            return "󰙯";
        if (a.includes("thunderbird") || a.includes("betterbird"))
            return "mail";
        if (a.includes("steam"))
            return "sports_esports";
        if (a.includes("qbittorrent"))
            return "download";
        if (a.includes("libreoffice"))
            return "description";
        if (a.includes("imv") || a.includes("image"))
            return "image";
        if (a.includes("vlc") || a.includes("mpv"))
            return "movie";
        if (t.includes("whatsapp") || a.includes("zapzap"))
            return "󰖣";
        return "web_asset";
    }

    property bool allowed: true          // the Bar tab can switch it off
    visible: allowed && win !== null && title !== ""
    implicitWidth: horizontal ? (visible ? column.implicitWidth + 16 : 0) : 38
    implicitHeight: horizontal ? 38 : (visible ? column.implicitHeight + 12 : 0)

    Line {
        id: column
        horizontal: root.horizontal
        anchors.centerIn: parent
        spacing: 6

        Text {
            text: root.icon
            color: root.theme.accent
            font {
                family: "Material Symbols Outlined"
                pixelSize: 17
            }
        }
        VerticalText {
            theme: root.theme
            horizontal: root.horizontal
            text: root.title
            maxLength: root.maxLength
        }
    }
}
