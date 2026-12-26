// ToastMorph.qml
// Toasts growing out of the bar, like the cards: one shape in the bar's
// colour, joined with curves, holding up to three notifications. It grows
// from just under the top of the side bar (top bar: down from its right end,
// by the status icons); if a card is open there, it uses the other end
// instead so the two never overlap.
import QtQuick
import Quickshell
import "windows"

Item {
    id: root

    property var theme
    property var service                 // services/Notifications.qml
    property var morph                   // CardMorph, to stay out of its way
    property Item barRect
    property var barSettings             // the Bar tab: background opacity
    readonly property real bgOpacity: barSettings ? barSettings.bgOpacity : 1
    property string edge: "left"         // "left" or "top"
    readonly property bool horizontal: edge === "top"

    readonly property bool active: service && service.popups.length > 0
    readonly property real fillet: 16
    readonly property real barRadius: barRect ? barRect.radius : 16
    readonly property real topY: barRect ? barRect.y + barRadius + fillet : 0
    readonly property real bottomY: barRect ? barRect.y + barRect.height - barRadius - fillet : height
    readonly property real leftX: barRect ? barRect.x + barRadius + fillet : 0
    readonly property real rightX: barRect ? barRect.x + barRect.width - barRadius - fillet : width

    readonly property real fullW: 360 + 16
    readonly property real fullH: stack.implicitHeight + 16

    // A card open where the toasts would go? Then use the other end of the bar.
    readonly property bool atBottom: !!(morph && morph.open && morph.region.visible
        && (horizontal ? morph.region.x + morph.region.width > rightX - fullW - 24
                       : morph.region.y < topY + fullH + 24))

    Item {
        id: blob
        // Side bar: grows sideways. Top bar: grows downwards.
        x: root.horizontal ? (root.atBottom ? root.leftX : root.rightX - width)
                           : (root.barRect ? root.barRect.x + root.barRect.width - 4 : 0)
        y: root.horizontal ? (root.barRect ? root.barRect.y + root.barRect.height - 4 : 0)
                           : (root.atBottom ? root.bottomY - height : root.topY)
        width: root.active || root.horizontal ? root.fullW : 0
        height: root.active ? root.fullH : root.horizontal ? 0 : 60
        visible: root.horizontal ? height > 1 : width > 1
        clip: true

        // Opening: Caelestia's expressive spring curve (as cards). Closing (the
        // last toast going away) is slower and eased at both ends.
        Behavior on width { NumberAnimation { duration: root.active ? 500 : 420; easing.type: root.active ? Easing.BezierSpline : Easing.InOutCubic; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] } }
        Behavior on height { NumberAnimation { duration: root.active ? 500 : 420; easing.type: root.active ? Easing.BezierSpline : Easing.InOutCubic; easing.bezierCurve: [0.38, 1.21, 0.22, 1, 1, 1] } }
        Behavior on x { enabled: root.horizontal; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on y { enabled: !root.horizontal; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }


        Column {
            id: stack
            x: 12
            y: 8
            width: 360
            spacing: 0
            opacity: (root.horizontal ? blob.height > root.fullH * 0.7 : blob.width > root.fullW * 0.7) ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140 } }
            move: Transition { NumberAnimation { properties: "y"; duration: 220; easing.type: Easing.OutCubic } }

            Repeater {
                model: ScriptModel { values: root.service ? root.service.popups : [] }
                Column {
                    required property var modelData
                    required property int index
                    width: stack.width
                    // Thin divider between toasts
                    Rectangle {
                        visible: index > 0
                        width: parent.width - 28
                        x: 14
                        height: 1
                        color: Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.08)
                    }
                    ToastCard {
                        width: parent.width
                        framed: false
                        theme: root.theme
                        service: root.service
                        notif: modelData
                    }
                }
            }
        }
    }

    // The card's shape: body plus the curves into the bar, drawn under the
    // content. It follows the bar's background opacity (Bar tab), drawn as
    // one layer so the overlapping pieces don't show as darker stripes, and
    // while see-through it meets the bar edge to edge instead of tucking under.
    Item {
        id: shell
        // just the card and its curves (a small layer, not the whole screen)
        readonly property real pad: root.fillet + 2
        x: blob.x - pad
        y: blob.y - pad
        width: blob.width + pad * 2
        height: blob.height + pad * 2
        z: -1
        visible: blob.visible
        opacity: root.bgOpacity
        layer.enabled: opacity < 1
        // see-through: start exactly at the bar's edge (any overlap doubles
        // up as a darker line); solid: tuck 4px under it as before
        readonly property real tuck: opacity < 1 ? 4 : 0
        readonly property real bx: blob.x + (root.horizontal ? 0 : tuck)
        readonly property real by: blob.y + (root.horizontal ? tuck : 0)
        readonly property real bw: Math.max(0, blob.width - (root.horizontal ? 0 : tuck))
        readonly property real bh: Math.max(0, blob.height - (root.horizontal ? tuck : 0))

        Item {
            x: -shell.x
            y: -shell.y
            // children placed in the morph's coordinates

            // Body: rounded away from the bar, square where it joins the bar
            Rectangle {
                x: shell.bx
                y: shell.by
                width: shell.bw
                height: shell.bh
                radius: 18
                color: root.theme.bg
            }
            Rectangle {
                x: shell.bx
                y: shell.by
                width: root.horizontal ? shell.bw : Math.min(shell.bw, 20)
                height: root.horizontal ? Math.min(shell.bh, 20) : shell.bh
                color: root.theme.bg
            }

            Fillet {
                flip: root.horizontal
                mirror: root.horizontal
                r: Math.min(root.fillet, root.horizontal ? blob.height : blob.width)
                fill: root.theme.bg
                visible: blob.visible
                x: root.horizontal ? blob.x - r + 1 : blob.x + Math.max(3, shell.tuck)
                y: root.horizontal ? blob.y + Math.max(3, shell.tuck) : blob.y - r + 1
            }
            Fillet {
                flip: true
                r: Math.min(root.fillet, root.horizontal ? blob.height : blob.width)
                fill: root.theme.bg
                visible: blob.visible
                x: root.horizontal ? blob.x + blob.width - 1 : blob.x + Math.max(3, shell.tuck)
                y: root.horizontal ? blob.y + Math.max(3, shell.tuck) : blob.y + blob.height - 1
            }
        }
    }

    // For the window's input mask
    readonly property Item region: blob
}
