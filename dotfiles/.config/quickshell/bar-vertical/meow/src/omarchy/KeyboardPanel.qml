// Stand-in for Omarchy's qs.Ui KeyboardPanel (Meowarchy cat, ../): the pet
// card. Its content isn't drawn here: while open it's handed to the bar's
// card morph (CardMorph's "pet" card), so it grows out of the bar like the
// other cards, and handed back when that card closes.
import QtQuick

Item {
    id: root
    property Item anchorItem
    property var owner                   // the cat (PetWidget)
    property var bar
    property bool open: false
    property Item focusTarget
    property real contentWidth: 300
    property real contentHeight: 200
    default property alias content: bodyItem.data
    readonly property Item body: bodyItem

    function fittedContentWidth(w) { return w; }
    function fittedContentHeight(h) { return h; }

    readonly property var morph: owner ? owner.morph : null
    visible: false

    Item {
        id: bodyItem
        width: root.contentWidth
        height: root.contentHeight
    }

    function sync() {
        if (!morph)
            return;
        if (open) {
            morph.petPanel = root;
            if (morph.kind !== "pet")
                morph.toggle("pet", anchorItem);
        } else if (morph.kind === "pet" && morph.petPanel === root) {
            morph.close();
        }
    }
    onOpenChanged: sync()
    Component.onCompleted: sync()
    Component.onDestruction: if (morph && morph.petPanel === root) morph.petPanel = null

    // The card was closed from the bar's side (Esc, clicking elsewhere,
    // another card): tell the cat
    Connections {
        target: root.morph
        function onKindChanged() {
            if (root.morph.kind !== "pet" && root.open && root.owner)
                root.owner.close();
        }
    }
    onFocusTargetChanged: if (open && focusTarget) focusTarget.forceActiveFocus()
}
