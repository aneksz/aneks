// ToastMorph.qml
// Toasts growing out of the bar, like the cards: one shape in the bar's
// colour, joined with curves, holding up to three notifications. It grows
// from just under the top of the bar; if a card is open there, it grows from
// the bottom instead so the two never overlap.
import QtQuick
import Quickshell
import "windows"

Item {
    id: root

    property var theme
    property var service                 // services/Notifications.qml
    property var morph                   // CardMorph, to stay out of its way
    property Item barRect

    readonly property bool active: service && service.popups.length > 0
    readonly property real fillet: 16
    readonly property real barRadius: barRect ? barRect.radius : 16
    readonly property real topY: barRect ? barRect.y + barRadius + fillet : 0
    readonly property real bottomY: barRect ? barRect.y + barRect.height - barRadius - fillet : height

    readonly property real fullW: 360 + 16
    readonly property real fullH: stack.implicitHeight + 16

    // A card open where the toasts would go? Then use the bottom of the bar.
    readonly property bool atBottom: morph && morph.open && morph.region.visible
        && morph.region.y < topY + fullH + 24

    Item {
        id: blob
        x: root.barRect ? root.barRect.x + root.barRect.width - 4 : 0
        width: root.active ? root.fullW : 0
        height: root.active ? root.fullH : 60
        y: root.atBottom ? root.bottomY - height : root.topY
        visible: width > 1
        clip: true

        Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }

        Rectangle { anchors.fill: parent; radius: 18; color: root.theme.bg }
        Rectangle { width: Math.min(parent.width, 20); height: parent.height; color: root.theme.bg }

        Column {
            id: stack
            x: 12
            y: 8
            width: 360
            spacing: 0
            opacity: blob.width > root.fullW * 0.7 ? 1 : 0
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

    Fillet {
        r: Math.min(root.fillet, blob.width)
        fill: root.theme.bg
        visible: blob.visible
        x: blob.x + 3
        y: blob.y - r + 1
    }
    Fillet {
        flip: true
        r: Math.min(root.fillet, blob.width)
        fill: root.theme.bg
        visible: blob.visible
        x: blob.x + 3
        y: blob.y + blob.height - 1
    }

    // For the window's input mask
    readonly property Item region: blob
}
