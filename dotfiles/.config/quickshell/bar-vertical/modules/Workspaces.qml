// modules/Workspaces.qml
// Vertical workspace indicator: the active one is a tall accent pill,
// workspaces with windows are dots, empty ones are faint dots.
// Click to switch, scroll to move through them.
import QtQuick
import Quickshell.Hyprland

Item {
    id: root

    property var theme
    property var monitor                 // HyprlandMonitor this bar sits on
    property int shown: 5                // always show at least this many
    property int padding: 12             // space before the first dot and after the last
    property bool horizontal: false      // top bar: dots in a row

    // pointer on / off a workspace with windows (Bar shows its preview card)
    signal peek(Item dot, int wsId, bool on)

    readonly property int activeId: monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1
    readonly property var occupied: {
        const ids = {};
        for (const ws of Hyprland.workspaces.values)
            if (ws.id > 0 && ws.toplevels && ws.toplevels.values.length > 0)
                ids[ws.id] = true;
        return ids;
    }
    readonly property int count: {
        let n = shown;
        for (const ws of Hyprland.workspaces.values)
            if (ws.id > n)
                n = ws.id;
        return n;
    }

    // Hyprland 0.57 (Lua config) dispatcher syntax, as bar2 uses
    function goTo(target) {
        Hyprland.dispatch(`hl.dsp.focus({ workspace = "${target}" })`);
    }

    implicitWidth: horizontal ? column.implicitWidth + padding * 2 : 38
    implicitHeight: horizontal ? 38 : column.implicitHeight + padding * 2

    Rectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: 12
        color: root.theme.surfaceAlt
        opacity: 0.6
    }

    Line {
        id: column
        horizontal: root.horizontal
        anchors.centerIn: parent
        spacing: 7

        Repeater {
            model: root.count

            Rectangle {
                readonly property int wsId: index + 1
                readonly property bool isActive: wsId === root.activeId
                readonly property bool isOccupied: !!root.occupied[wsId]
                readonly property bool hovered: wsMouse.containsMouse   // for the card's hover checks

                // Dots 10 px across; the active one is a 28 px pill
                width: root.horizontal && isActive ? 28 : 10
                height: !root.horizontal && isActive ? 28 : 10
                radius: 5
                color: isActive ? root.theme.accent
                     : wsMouse.containsMouse ? root.theme.fg
                     : isOccupied ? root.theme.fg1 : root.theme.inactive
                opacity: isActive || isOccupied || wsMouse.containsMouse ? 1 : 0.55
                Behavior on height { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: 150 } }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    anchors.margins: -5
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goTo(String(parent.wsId))
                    onContainsMouseChanged: root.peek(parent, parent.wsId, containsMouse && parent.isOccupied)
                }
            }
        }
    }

    WheelHandler {
        onWheel: e => root.goTo(e.angleDelta.y > 0 ? "r-1" : "r+1")
    }
}
