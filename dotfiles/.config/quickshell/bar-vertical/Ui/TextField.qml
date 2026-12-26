// Stand-in for Omarchy's qs.Ui TextField (Meowarchy cat, meow/): the pet
// card's rename box, styled like the bar's search fields.
import QtQuick
import "../Commons" as Commons

Rectangle {
    id: root
    property alias text: input.text
    property alias maximumLength: input.maximumLength
    property string placeholderText: ""
    signal accepted()

    function selectAll() { input.selectAll(); }
    onActiveFocusChanged: if (activeFocus) input.forceActiveFocus()

    implicitHeight: input.implicitHeight + 12
    radius: height / 2
    color: Qt.alpha(Commons.Color.popups.text, 0.08)
    border.width: 1
    border.color: input.activeFocus ? Qt.alpha(Commons.Color.accent, 0.7) : Qt.alpha(Commons.Color.popups.text, 0.15)
    opacity: enabled ? 1 : 0.5

    TextInput {
        id: input
        anchors { left: parent.left; right: parent.right; leftMargin: 12; rightMargin: 12; verticalCenter: parent.verticalCenter }
        color: Commons.Color.popups.text
        selectionColor: Qt.alpha(Commons.Color.accent, 0.35)
        clip: true
        font { family: Commons.Style.font.family; pixelSize: 13 }
        onAccepted: root.accepted()

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: root.placeholderText
            color: Qt.alpha(Commons.Color.popups.text, 0.5)
            font: input.font
        }
    }
}
