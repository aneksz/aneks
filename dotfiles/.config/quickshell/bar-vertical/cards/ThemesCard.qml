// cards/ThemesCard.qml
// Theme switcher: every theme in ~/.config/themes as a card with its
// wallpaper and colours. Click one to apply it with apply-theme.sh.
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

    function apply(name) {
        if (name === current || applying !== "")
            return;
        applying = name;
        Quickshell.execDetached(["sh", "-c",
            'echo "$1" > "$HOME/.config/.current_theme" && "$HOME/.config/themes/apply-theme.sh" "$1"', "sh", name]);
        applyTimeout.restart();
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
        subtitle: root.applying !== "" ? "Applying " + root.pretty(root.applying) + "…"
                : root.current !== "" ? "Current: " + root.pretty(root.current) : root.themes.length + " themes"
    }

    GridView {
        id: grid
        Layout.fillWidth: true
        Layout.preferredHeight: root.listHeight
        clip: true
        cellWidth: width / 2
        cellHeight: 152
        model: root.themes
        boundsBehavior: Flickable.StopAtBounds

        // Start scrolled to the current theme
        onCountChanged: {
            const i = root.themes.findIndex(t => t.name === root.current);
            if (i >= 0)
                positionViewAtIndex(i, GridView.Contain);
        }

        delegate: Item {
            required property var modelData
            readonly property bool isCurrent: modelData.name === root.current
            readonly property bool isApplying: modelData.name === root.applying
            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                anchors { fill: parent; margins: 5 }
                radius: 14
                color: modelData.bg || root.theme.surfaceAlt
                border.width: isCurrent ? 2 : 1
                border.color: isCurrent ? root.theme.accent : Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, cellMouse.containsMouse ? 0.25 : 0.08)
                scale: cellMouse.pressed ? 0.97 : 1.0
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
                    onClicked: root.apply(modelData.name)
                }
            }
        }
    }
}
