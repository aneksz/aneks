// windows/Toasts.qml
// Toast stack in the top-left corner, just right of the bar. Newest on top,
// up to three at once (services/Notifications.qml decides).
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root

    property var theme
    property var service                 // services/Notifications.qml
    property int leftOffset: 62          // bar width + gaps

    visible: service.popups.length > 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "notifications"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true }
    margins { top: 8; left: leftOffset }
    implicitWidth: 360
    implicitHeight: Math.max(1, stack.implicitHeight)
    color: "transparent"

    Column {
        id: stack
        width: parent.width
        spacing: 8

        move: Transition { NumberAnimation { properties: "y"; duration: 220; easing.type: Easing.OutCubic } }

        Repeater {
            // ScriptModel keeps existing toasts when the list changes, so their
            // timers and animations aren't restarted by a new arrival
            model: ScriptModel { values: root.service.popups }
            ToastCard {
                required property var modelData
                theme: root.theme
                service: root.service
                notif: modelData
            }
        }
    }
}
