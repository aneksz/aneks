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
    property var capture                 // services/Capture.qml
    property Item barRect                // the bar's background (in the bar's window)
    property string edge: "left"         // which edge the bar is on: "left", "right", "top" or "bottom"
    property string dockTarget: ""       // while dragging: the edge it'd go to if let go now
    // dragging the bar to the other edge (Bar.qml): show where it'd go
    property bool docking: false
    // while docking, this window takes the pointer over the whole screen, in
    // case the bar lost it mid-drag (Bar.qml's dockHover / dockDrop / dockCancel)
    signal dockMoved(real x, real y)
    signal dockDropped()
    signal dockCancelled()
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
        item: root.docking ? dockCatcher : morph.pinned ? clickAway : morph.region
        Region {
            item: morph.pinned ? barHole : null
            intersection: Intersection.Subtract
        }
        Region { item: morph.pinned ? morph.region : null }
        Region { item: toasts.region }
    }

    // The bar in this window's (the screen's) coordinates. The bar's own
    // window starts at the screen's top-left, except on the right or bottom
    // edge, so shift it there; cards, toasts and the click hole use this.
    readonly property real barOriginX: edge === "right" && barRect && barRect.parent ? width - barRect.parent.width : 0
    readonly property real barOriginY: edge === "bottom" && barRect && barRect.parent ? height - barRect.parent.height : 0
    Item {
        id: barArea
        readonly property real radius: root.barRect ? root.barRect.radius : 16
        x: root.barOriginX + (root.barRect ? root.barRect.x : 0)
        y: root.barOriginY + (root.barRect ? root.barRect.y : 0)
        width: root.barRect ? root.barRect.width : 0
        height: root.barRect ? root.barRect.height : 0
    }

    // While the bar's being dragged: a ghost bar at each edge it can go to,
    // faint on the way, solid on the one it'd go to if let go now (no text)
    Repeater {
        model: ["left", "right", "top", "bottom"]
        Rectangle {
            required property string modelData
            readonly property bool flat: modelData === "top" || modelData === "bottom"
            readonly property bool hot: root.dockTarget === modelData
            visible: opacity > 0
            opacity: !root.docking || modelData === root.edge ? 0 : hot ? 1 : 0.4
            Behavior on opacity { NumberAnimation { duration: 160 } }
            x: modelData === "right" ? root.width - root.barGap - width : root.barGap
            y: modelData === "bottom" ? root.height - root.barGap - height : root.barGap
            width: flat ? root.width - root.barGap * 2 : root.barThickness
            height: flat ? root.barThickness : root.height - root.barGap * 2
            radius: root.barSettings ? root.barSettings.radius : 16
            color: Qt.alpha(root.theme.accent, hot ? 0.28 : 0.1)
            border.width: 2
            border.color: Qt.alpha(root.theme.accent, hot ? 0.9 : 0.45)
        }
    }

    // Docking: the whole screen follows the pointer and takes the drop
    MouseArea {
        id: dockCatcher
        anchors.fill: parent
        z: 100
        enabled: root.docking
        visible: root.docking
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.ClosedHandCursor
        onPositionChanged: e => root.dockMoved(e.x, e.y)
        // Taking over from the bar, the button's usually still down from
        // the drag, and its release doesn't count here; so a press does:
        // near an edge moves the bar there (the lit ghost), anywhere else
        // cancels. A press-and-release here works the same.
        onPressed: e => {
            root.dockMoved(e.x, e.y);
            if (root.dockTarget !== "" && e.button === Qt.LeftButton) root.dockDropped();
            else root.dockCancelled();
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
        x: barArea.x
        y: barArea.y
        width: barArea.width
        height: barArea.height
    }

    // Toasts grow out of the bar too (drawn under the cards)
    ToastMorph {
        id: toasts
        anchors.fill: parent
        theme: root.theme
        service: root.notifications
        morph: morph
        barSettings: root.barSettings
        barRect: barArea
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
        capture: root.capture
        barRect: barArea
        barOriginX: root.barOriginX
        barOriginY: root.barOriginY
        edge: root.edge
    }
}
