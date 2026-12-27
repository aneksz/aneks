// cards/ThemesCard.qml
// Theme switcher: every theme in ~/.config/themes as a card with its
// wallpaper and colours. Click one to apply it with apply-theme.sh.
// Type to filter (the search box in the top right has the keyboard as soon
// as the tab opens). The arrow keys move a highlight between the cards and
// Enter applies the highlighted one (the first match while searching);
// Esc clears the search.
// The shuffle button applies a random theme (from the matches, if searching).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

ColumnLayout {
    id: root
    property var theme
    property int listHeight: 440

    property var themes: []
    property string applying: ""
    readonly property string current: currentFile.text().trim()

    // Search: matches the folder name or its pretty form ("tokyo night", "rose")
    property string filter: ""
    readonly property var shown: {
        const f = filter.trim().toLowerCase();
        if (f === "")
            return themes;
        return themes.filter(t => t.name.toLowerCase().includes(f.replace(/ /g, "-"))
                               || pretty(t.name).toLowerCase().includes(f));
    }

    // Keyboard highlight: starts on the current theme, follows the arrows
    // (and the mouse), goes to the first match when you type
    property int kbIndex: 0
    readonly property int columns: 2
    function moveKb(step) {
        if (shown.length === 0) return;
        kbIndex = Math.max(0, Math.min(shown.length - 1, kbIndex + step));
        grid.positionViewAtIndex(kbIndex, GridView.Contain);
    }
    function syncKbToCurrent() {
        if (filter.trim() !== "") return;
        const i = shown.findIndex(t => t.name === current);
        kbIndex = i >= 0 ? i : 0;
    }
    onFilterChanged: kbIndex = 0
    onShownChanged: {
        if (kbIndex > shown.length - 1) kbIndex = Math.max(0, shown.length - 1);
    }

    function apply(name) {
        if (name === current || applying !== "")
            return;
        applying = name;
        Quickshell.execDetached(["sh", "-c",
            'echo "$1" > "$HOME/.config/.current_theme" && "$HOME/.config/themes/apply-theme.sh" "$1"', "sh", name]);
        applyTimeout.restart();
    }

    // A random theme other than the current one, from what's shown
    function applyRandom() {
        const pool = shown.filter(t => t.name !== current);
        if (pool.length > 0)
            apply(pool[Math.floor(Math.random() * pool.length)].name);
    }

    function pretty(name) {
        return name.split("-").map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ");
    }

    // The theme script writes this file; watching it tells us when a switch landed
    FileView {
        id: currentFile
        path: Quickshell.env("HOME") + "/.config/.current_theme"
        watchChanges: true
        onFileChanged: reload()
    }
    onCurrentChanged: applying = ""
    Timer { id: applyTimeout; interval: 8000; onTriggered: root.applying = "" }

    Process {
        running: true
        command: ["bash", Quickshell.shellDir + "/scripts/themes.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                const list = [];
                for (const line of text.trim().split("\n")) {
                    try { list.push(JSON.parse(line)); } catch (e) {}
                }
                root.themes = list;
            }
        }
    }

    spacing: 12
    width: 400

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: "palette"
        title: "Themes"
        // "Current: Sumi · 42 themes" (or "3 of 42" while searching)
        readonly property string count: root.filter.trim() !== ""
            ? root.shown.length + " of " + root.themes.length
            : root.themes.length + " themes"
        subtitle: root.applying !== "" ? "Applying " + root.pretty(root.applying) + "…"
                : root.current !== "" ? "Current: " + root.pretty(root.current) + " · " + count : count
        extras: [
            IconButton {
                theme: root.theme
                icon: "shuffle"
                size: 32
                onClicked: root.applyRandom()
            },
            // Search pill, as in the Island bar's switcher
            Rectangle {
                width: 150
                height: 32
                radius: 16
                color: root.theme.surfaceAlt
                border.width: search.text !== "" ? 1 : 0
                border.color: Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.6)

                Text {
                    id: searchIcon
                    anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                    text: "search"
                    color: root.theme.fg1
                    font { family: "Material Symbols Outlined"; pixelSize: 17 }
                }
                TextInput {
                    id: search
                    anchors { left: searchIcon.right; leftMargin: 6; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    color: root.theme.fg
                    clip: true
                    focus: true
                    font { family: root.theme.font; pixelSize: 12 }
                    selectionColor: Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.35)
                    onTextChanged: root.filter = text
                    // arrows move the highlight; Enter applies it
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Right) root.moveKb(1);
                        else if (event.key === Qt.Key_Left) root.moveKb(-1);
                        else if (event.key === Qt.Key_Down) root.moveKb(root.columns);
                        else if (event.key === Qt.Key_Up) root.moveKb(-root.columns);
                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            if (root.shown.length > 0) root.apply(root.shown[root.kbIndex].name);
                        } else return;        // typing goes to the search; Esc bubbles up
                        event.accepted = true;
                    }
                    Keys.onEscapePressed: event => {
                        if (text !== "") { text = ""; event.accepted = true; }
                        else event.accepted = false;      // empty: let Esc close the card
                    }
                    Component.onCompleted: Qt.callLater(() => search.forceActiveFocus())

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text === ""
                        text: "Search"
                        color: root.theme.fg1
                        opacity: 0.6
                        font: search.font
                    }
                }
            }
        ]
    }

    GridView {
        id: grid
        Layout.fillWidth: true
        Layout.preferredHeight: root.listHeight
        clip: true
        cellWidth: width / 2
        cellHeight: 152
        model: root.shown
        boundsBehavior: Flickable.StopAtBounds

        // Start on (and scrolled to) the current theme
        onCountChanged: {
            root.syncKbToCurrent();
            positionViewAtIndex(root.kbIndex, GridView.Contain);
        }

        delegate: Item {
            required property var modelData
            required property int index
            readonly property bool isKb: index === root.kbIndex
            readonly property bool isCurrent: modelData.name === root.current
            readonly property bool isApplying: modelData.name === root.applying
            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                anchors { fill: parent; margins: 5 }
                radius: 14
                color: modelData.bg || root.theme.surfaceAlt
                border.width: isCurrent || isKb ? 2 : 1
                border.color: isCurrent ? root.theme.accent
                            : isKb ? Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.7)
                            : Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.08)
                scale: cellMouse.pressed ? 0.97 : 1.0

                // the keyboard highlight on the current theme: a second ring inside
                Rectangle {
                    visible: isKb && isCurrent
                    anchors { fill: parent; margins: 3 }
                    radius: parent.radius - 3
                    color: "transparent"
                    border.width: 1.5
                    border.color: Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.7)
                    z: 5
                }
                Behavior on scale { NumberAnimation { duration: 90 } }

                ClippingRectangle {
                    id: thumb
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
                    height: 84
                    radius: 10
                    color: Qt.darker(modelData.bg || root.theme.surfaceAlt, 1.2)
                    Image {
                        anchors.fill: parent
                        source: modelData.thumb ? "file://" + modelData.thumb : ""
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(360, 200)
                        asynchronous: true
                    }
                    // Applying / current badge
                    Rectangle {
                        visible: isCurrent || isApplying
                        anchors { top: parent.top; right: parent.right; margins: 6 }
                        width: 24; height: 24; radius: 12
                        color: root.theme.accent
                        Text {
                            anchors.centerIn: parent
                            text: isApplying ? "progress_activity" : "check"
                            color: root.theme.bg
                            font { family: "Material Symbols Outlined"; pixelSize: 16 }
                            RotationAnimation on rotation { running: isApplying; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
                        }
                    }
                }

                RowLayout {
                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
                    spacing: 6
                    Text {
                        Layout.fillWidth: true
                        text: root.pretty(modelData.name)
                        color: modelData.fg || root.theme.fg
                        elide: Text.ElideRight
                        font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold }
                    }
                    Repeater {
                        model: [modelData.accent].concat(modelData.dots)
                        Rectangle {
                            required property var modelData
                            width: 10; height: 10; radius: 5
                            color: modelData || "transparent"
                        }
                    }
                }

                MouseArea {
                    id: cellMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: if (containsMouse) root.kbIndex = index
                    onClicked: root.apply(modelData.name)
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: root.filter !== "" && root.shown.length === 0
            text: "No themes match \u201c" + root.filter + "\u201d"
            color: root.theme.fg1
            font { family: root.theme.font; pixelSize: 13 }
        }
    }
}
