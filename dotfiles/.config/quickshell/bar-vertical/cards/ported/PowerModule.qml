// cards/ported/PowerModule.qml
// Ported from bar2/components/PowerModule.qml (Icon helper swapped for a plain
// Material Symbols Text, keyboard grabbed as soon as the card opens).
// Quick power menu, opened with SUPER+P (IPC: bar-call.sh power toggle)
// Keys: Left/Right (Up/Down) or Tab to move, Enter to run, 1-4 to run directly, Escape to close.
// vertical: true stacks the buttons in a narrow column without the label
// (the bar card uses this, so it takes little room beside the bar).
// Caelestia-style: rounded-square buttons with Tofu (the bar's cat) in the
// middle, acting out whichever one you're on.
import QtQuick
import Quickshell

Item {
    id: root

    required property var theme
    signal closeRequested()

    property bool vertical: false

    // In menu order; Tofu sits between the second and third. `pose` is what
    // she does while that button is selected.
    readonly property var actions: [
        { label: "Log Out",   icon: "logout",             pose: "petBow",  cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"] },
        { label: "Power Off", icon: "power_settings_new", pose: "sleep",   cmd: ["systemctl", "poweroff"] },
        { label: "Lock",      icon: "lock",               pose: "rest",    cmd: ["quickshell", "-p", Quickshell.env("HOME") + "/.config/quickshell/lock/shell.qml"] },
        { label: "Reboot",    icon: "restart_alt",        pose: "stretch", cmd: ["systemctl", "reboot"] }
    ]
    readonly property int lockIndex: 2
    readonly property int catSlot: 2          // Tofu goes before actions[catSlot]
    property int selected: lockIndex

    // size the host can use for the power panel
    implicitWidth: content.implicitWidth + (vertical ? 0 : 64)
    implicitHeight: content.implicitHeight + (vertical ? 0 : 48)

    function run(i) {
        const a = actions[i]
        if (!a) return
        root.closeRequested()                 // close the menu first so the lock screen etc. isn't covered
        Quickshell.execDetached(a.cmd)
    }

    // Every time the menu opens: start on Lock (the harmless one) and grab the keyboard
    onVisibleChanged: {
        if (visible) {
            selected = lockIndex
            Qt.callLater(() => root.forceActiveFocus())
        }
    }

    // In the morph card it's created already visible, so grab the keys on creation too
    Component.onCompleted: if (visible) Qt.callLater(() => root.forceActiveFocus())

    focus: visible
    Keys.onLeftPressed:    selected = (selected + actions.length - 1) % actions.length
    Keys.onRightPressed:   selected = (selected + 1) % actions.length
    Keys.onUpPressed:      selected = (selected + actions.length - 1) % actions.length
    Keys.onDownPressed:    selected = (selected + 1) % actions.length
    Keys.onTabPressed:     selected = (selected + 1) % actions.length
    Keys.onBacktabPressed: selected = (selected + actions.length - 1) % actions.length
    Keys.onReturnPressed:  run(selected)
    Keys.onEnterPressed:   run(selected)
    Keys.onEscapePressed:  closeRequested()
    Keys.onPressed: function(event) {
        const n = event.key - Qt.Key_1
        if (n >= 0 && n < actions.length) {
            run(n)
            event.accepted = true
        }
    }

    Column {
        id: content
        anchors.centerIn: parent
        anchors.verticalCenterOffset: root.vertical ? 0 : 3   // nudge down: the label line has empty space below the letters
        spacing: 4

        // Rounded-square buttons, a row or (vertical) a column, Tofu in the middle
        Grid {
            anchors.horizontalCenter: parent.horizontalCenter
            columns: root.vertical ? 1 : root.actions.length + 1
            spacing: root.vertical ? 10 : 14
            horizontalItemAlignment: Grid.AlignHCenter
            verticalItemAlignment: Grid.AlignVCenter

            Repeater {
                model: root.actions.length + 1
                delegate: Loader {
                    required property int index
                    // the cat's slot, else action (index, minus one past her)
                    readonly property int action: index < root.catSlot ? index : index - 1
                    sourceComponent: index === root.catSlot ? catSlot : button
                    onLoaded: if (index !== root.catSlot) item.index = action
                }
            }
        }

        // name of the selected action: slides up when it changes
        Item {
            id: labelBox
            visible: !root.vertical
            anchors.horizontalCenter: parent.horizontalCenter
            width: 160
            height: 22
            clip: true

            Text {
                id: labelText
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 15; bold: true }
                Component.onCompleted: text = root.actions[root.selected].label
            }

            Connections {
                target: root
                function onSelectedChanged() { labelAnim.restart() }
            }

            SequentialAnimation {
                id: labelAnim
                ParallelAnimation {
                    NumberAnimation { target: labelText; property: "y"; to: -10; duration: 90; easing.type: Easing.InCubic }
                    NumberAnimation { target: labelText; property: "opacity"; to: 0; duration: 90 }
                }
                ScriptAction { script: labelText.text = root.actions[root.selected].label }
                PropertyAction { target: labelText; property: "y"; value: 10 }
                ParallelAnimation {
                    NumberAnimation { target: labelText; property: "y"; to: 0; duration: 150; easing.type: Easing.OutCubic }
                    NumberAnimation { target: labelText; property: "opacity"; to: 1; duration: 150 }
                }
            }
        }
    }

    Component {
        id: button
        Rectangle {
            id: btn
            property int index: 0
            readonly property var modelData: root.actions[index]
            readonly property bool isSelected: root.selected === index

            width: 56
            height: 56
            radius: 18
            color: isSelected ? root.theme.accent : root.theme.bgAlt
            border.width: 1
            border.color: isSelected ? "transparent" : Qt.rgba(1, 1, 1, 0.06)
            scale: btnMouse.pressed ? 0.94 : 1.0

            Behavior on color { ColorAnimation { duration: 120 } }
            Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }

            Text {
                anchors.centerIn: parent
                text: btn.modelData.icon
                color: btn.isSelected ? root.theme.bg : root.theme.fg
                font { family: "Material Symbols Outlined"; pixelSize: 26 }
                Behavior on color { ColorAnimation { duration: 120 } }
            }

            MouseArea {
                id: btnMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.selected = btn.index
                onClicked: root.run(btn.index)
            }
        }
    }

    // Tofu, from the bar's cat drawings (meow/src/CatIcon.qml), in her
    // coat of the theme's text colour. She acts out the selected button and
    // hops a little when it changes.
    Component {
        id: catSlot
        Item {
            id: slot
            width: 56
            height: 64
            property int frame: 0
            Timer {
                interval: 260
                running: root.visible
                repeat: true
                onTriggered: slot.frame++
            }
            Loader {
                id: cat
                anchors.horizontalCenter: parent.horizontalCenter
                // centre what's drawn, not her box (see CatIcon.artOffsetX)
                anchors.horizontalCenterOffset: item ? item.artOffsetX : 0
                anchors.bottom: parent.bottom
                source: Qt.resolvedUrl("../../meow/src/CatIcon.qml")
                onLoaded: {
                    item.iconSize = 40;
                    item.showBadges = false;        // her dream cloud would poke out of the card
                    item.iconColor = Qt.binding(() => root.theme.fg);
                    item.detailColor = Qt.binding(() => root.theme.bg);
                    item.pose = Qt.binding(() => root.actions[root.selected].pose);
                    item.frameIndex = Qt.binding(() => slot.frame);
                }
                transform: Translate { id: hop }
            }
            Connections {
                target: root
                function onSelectedChanged() { hopAnim.restart(); slot.frame = 0; }
            }
            SequentialAnimation {
                id: hopAnim
                NumberAnimation { target: hop; property: "y"; to: -6; duration: 110; easing.type: Easing.OutCubic }
                NumberAnimation { target: hop; property: "y"; to: 0; duration: 180; easing.type: Easing.OutBounce }
            }
        }
    }
}
