// windows/CardWindow.qml
// A transparent full-screen layer above the bar that the cards and toasts grow in.
// It never moves or resizes, and it ignores the bar's reserved space, so
// opening and closing cards doesn't make Hyprland re-lay out windows.
// Only the card takes the mouse; while a card is pinned, the rest of the
// screen (except the bar) catches a click to close it.
import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: root

    property var theme
    property var stats
    property var network
    property var media
    property var weather
    property var notifications
    property var toggles
    property var barSettings
    property var repo
    property var timer                   // services/TimerService.qml
    property Item barRect                // the bar's background (in the bar's window)
    property string edge: "left"         // which edge the bar is on: "left" or "top"
    // dragging the bar to the other edge (Bar.qml): show where it'd go
    property bool docking: false
    property bool dockHot: false         // over the drop zone: let go to move
    property int barGap: 10
    property int barThickness: 42
    readonly property alias morph: morph

    WlrLayershell.namespace: "bar-vertical-cards"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: morph.pinned ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    // Idle: just the card. Pinned: everything except the bar, plus the card.
    mask: Region {
        item: morph.pinned ? clickAway : morph.region
        Region {
            item: morph.pinned ? barHole : null
            intersection: Intersection.Subtract
        }
        Region { item: morph.pinned ? morph.region : null }
        Region { item: toasts.region }
    }

    // The ghost bar at the other edge while the bar's being dragged: faint
    // while you're on the way, solid once letting go would move it there
    Rectangle {
        id: dockGhost
        readonly property bool toTop: root.edge === "left"
        visible: opacity > 0
        opacity: !root.docking ? 0 : root.dockHot ? 1 : 0.45
        Behavior on opacity { NumberAnimation { duration: 160 } }
        x: root.barGap
        y: root.barGap
        width: toTop ? root.width - root.barGap * 2 : root.barThickness
        height: toTop ? root.barThickness : root.height - root.barGap * 2
        radius: root.barSettings ? root.barSettings.radius : 16
        color: Qt.alpha(root.theme.accent, root.dockHot ? 0.28 : 0.12)
        border.width: 2
        border.color: Qt.alpha(root.theme.accent, root.dockHot ? 0.9 : 0.5)
        Text {
            anchors.centerIn: parent
            rotation: dockGhost.toTop ? 0 : -90
            text: root.dockHot ? "Let go to move the bar here" : "Drag here to move the bar"
            color: root.theme.fg
            font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
        }
    }

    MouseArea {
        id: clickAway
        anchors.fill: parent
        enabled: morph.pinned
        onClicked: morph.close()
    }

    // Where the bar is, so clicks there still reach it while a card is pinned
    Item {
        id: barHole
        x: root.barRect ? root.barRect.x : 0
        y: root.barRect ? root.barRect.y : 0
        width: root.barRect ? root.barRect.width : 0
        height: root.barRect ? root.barRect.height : 0
    }

    // Toasts grow out of the bar too (drawn under the cards)
    ToastMorph {
        id: toasts
        anchors.fill: parent
        theme: root.theme
        service: root.notifications
        morph: morph
        barSettings: root.barSettings
        barRect: root.barRect
        edge: root.edge
    }

    CardMorph {
        id: morph
        anchors.fill: parent
        theme: root.theme
        stats: root.stats
        network: root.network
        media: root.media
        weather: root.weather
        notifications: root.notifications
        toggles: root.toggles
        barSettings: root.barSettings
        repo: root.repo
        timer: root.timer
        barRect: root.barRect
        edge: root.edge
    }
}
