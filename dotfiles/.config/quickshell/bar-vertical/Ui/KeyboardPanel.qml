// Stand-in for Omarchy's qs.Ui KeyboardPanel (Meowarchy cat, meow/): the pet
// card, a popup below the bar (or beside it when vertical) that takes the
// keyboard so the cat can be renamed. Clicking elsewhere closes it.
import QtQuick
import Quickshell
import "../Commons" as Commons

PopupWindow {
    id: root
    property Item anchorItem
    property var owner
    property var bar
    property bool open: false
    property Item focusTarget
    property real contentWidth: 300
    property real contentHeight: 200
    default property alias content: body.data

    function fittedContentWidth(w) { return w; }
    function fittedContentHeight(h) { return h; }

    readonly property bool sideways: !!(owner && owner.vertical)
    readonly property int gap: 14        // space between the bar and the card
    readonly property int pad: 16

    anchor.item: anchorItem
    anchor.edges: sideways ? Edges.Right : Edges.Bottom
    anchor.gravity: sideways ? Edges.Right : Edges.Bottom
    implicitWidth: contentWidth + pad * 2 + (sideways ? gap : 0)
    implicitHeight: contentHeight + pad * 2 + (sideways ? 0 : gap)
    color: "transparent"
    grabFocus: true
    visible: open

    // Dismissed by the compositor (click outside): tell the cat
    onVisibleChanged: {
        if (!visible && open && owner)
            owner.close();
        else if (visible && focusTarget)
            Qt.callLater(() => root.focusTarget.forceActiveFocus());
    }
    onFocusTargetChanged: if (visible && focusTarget) focusTarget.forceActiveFocus()

    Rectangle {
        x: root.sideways ? root.gap : 0
        y: root.sideways ? 0 : root.gap
        width: root.contentWidth + root.pad * 2
        height: root.contentHeight + root.pad * 2
        radius: 18
        color: Commons.Color.popups.background
        border.width: 1
        border.color: Qt.alpha(Commons.Color.popups.text, 0.12)
        opacity: root.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }

        Item {
            id: body
            x: root.pad
            y: root.pad
            width: root.contentWidth
            height: root.contentHeight
        }
    }
}
