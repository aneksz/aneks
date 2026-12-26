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
