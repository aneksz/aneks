// cards/NotificationsCard.qml
// Notification history with Do Not Disturb and Clear all.
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var theme
    property var notifications           // services/Notifications.qml
    property int listHeight: 340
    property int pageHeight: 0           // the control centre sets this so the page fills its panel
    readonly property bool empty: root.notifications.history.length === 0

    // ── Grouping (as in the Island bar) ─────────────────────────
    // Notifications with the same title ("Theme Updated" ×4) collapse into one
    // row with a count; click it to show them all underneath.
    property var expandedGroups: ({})            // title -> true while open
    function toggleGroup(title) {
        const next = Object.assign({}, expandedGroups);
        next[title] = !next[title];
        expandedGroups = next;
    }
    // Rows for the list: { type: "single" | "group" | "child", item, items, title, expanded }
    readonly property var displayRows: {
        const groups = [], byTitle = {};
        for (const n of root.notifications.history) {        // newest first
            const title = n.summary || "Notification";
            if (!byTitle[title]) {
                byTitle[title] = {
                    title: title,
                    items: []
                };
                groups.push(byTitle[title]);
            }
            byTitle[title].items.push(n);
        }
        const rows = [];
        for (const g of groups) {
            if (g.items.length === 1) {
                rows.push({
                    type: "single",
                    item: g.items[0]
                });
                continue;
            }
            const open = !!expandedGroups[g.title];
            rows.push({
                type: "group",
                title: g.title,
                items: g.items,
                item: g.items[0],
                expanded: open
            });
            if (open)
                for (const n of g.items)
                    rows.push({
                        type: "child",
                        item: n
                    });
        }
        return rows;
    }

    function ago(n) {
        const t = n.time || Date.now();
        const m = Math.floor((Date.now() - t) / 60000);
        return m < 1 ? "now" : m < 60 ? m + "m" : m < 1440 ? Math.floor(m / 60) + "h" : Math.floor(m / 1440) + "d";
    }

    spacing: 12
    width: 380
    height: pageHeight > 0 ? pageHeight : implicitHeight

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: root.notifications.dnd ? "notifications_off" : "notifications"
        tone: root.notifications.dnd ? root.theme.inactive : root.theme.accent
        title: "Notifications"
        // nothing under the title when empty: "All caught up!" is in the middle of the page
        subtitle: root.notifications.history.length === 0 ? "" : root.notifications.history.length + (root.notifications.history.length === 1 ? " notification" : " notifications")
        extras: [
            Toggle {
                theme: root.theme
                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                checked: root.notifications.dnd
                onToggled: root.notifications.dnd = !root.notifications.dnd
            },
            // Pill the same height as the DND switch
            Rectangle {
                visible: root.notifications.history.length > 0
                anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                width: clearRow.implicitWidth + 16
                height: 22
                radius: 11
                color: clearMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.3) : root.theme.surfaceAlt
                Behavior on color {
                    ColorAnimation {
                        duration: 120
                    }
                }
                Row {
                    id: clearRow
                    anchors.centerIn: parent
                    spacing: 4
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "clear_all"
                        color: root.theme.fg1
                        font {
                            family: "Material Symbols Outlined"
                            pixelSize: 14
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Clear"
                        color: root.theme.fg1
                        font {
                            family: root.theme.font
                            pixelSize: 11
                            weight: Font.DemiBold
                        }
                    }
                }
                MouseArea {
                    id: clearMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.notifications.clearAll()
                }
            }
        ]
    }

    Text {
        visible: root.notifications.dnd
        text: "Do Not Disturb"
        color: root.theme.fg1
        wrapMode: Text.Wrap
        Layout.fillWidth: true
        font {
            family: root.theme.font
            pixelSize: 11
        }
    }

    // Nothing here: a big bell in the middle of the page
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: root.pageHeight > 0 ? -1 : 160
        visible: root.empty

        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -20
            spacing: 14
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.notifications.dnd ? "notifications_off" : "notifications"
                color: root.theme.inactive
                font {
                    family: "Material Symbols Outlined"
                    pixelSize: 72
                    variableAxes: {
                        "FILL": 1
                    }
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "All caught up!"
                color: root.theme.fg1
                font {
                    family: root.theme.font
                    pixelSize: 16
                    weight: Font.Medium
                }
            }
        }
    }

    ListView {
        Layout.fillWidth: true
        visible: !root.empty
        Layout.fillHeight: root.pageHeight > 0
        Layout.preferredHeight: root.pageHeight > 0 ? -1 : Math.min(root.listHeight, contentHeight)
        clip: true
        spacing: 6
        model: root.displayRows
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
            id: tile
            required property var modelData
            readonly property bool isGroup: modelData.type === "group"
            readonly property bool isChild: modelData.type === "child"
            readonly property var n: modelData.item      // the notification shown (newest, for a group)

            // children sit indented under their group (the list places rows
            // itself, so the indent is inside the row)
            readonly property int indent: isChild ? 18 : 0
            width: ListView.view.width
            height: row.implicitHeight + 20
            color: "transparent"

            Rectangle {
                x: tile.indent
                width: parent.width - x
                height: parent.height
                radius: 12
                color: itemMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.15) : tile.isChild ? Qt.rgba(root.theme.surfaceAlt.r, root.theme.surfaceAlt.g, root.theme.surfaceAlt.b, 0.6) : root.theme.surfaceAlt
            }

            readonly property string glyph: root.notifications.glyphFor(n)
            readonly property string image: glyph === "" ? root.notifications.imageFor(n) : ""

            // Group: open / close it. Single or child: open the notification.
            MouseArea {
                id: itemMouse
                anchors.fill: parent
                anchors.leftMargin: tile.indent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: tile.isGroup ? root.toggleGroup(tile.modelData.title) : root.notifications.activate(tile.n)
            }

            RowLayout {
                id: row
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 10
                    leftMargin: 10 + tile.indent
                }
                spacing: 10

                Rectangle {
                    Layout.alignment: Qt.AlignTop
                    implicitWidth: 32
                    implicitHeight: 32
                    radius: glyph !== "" || !pic.visible ? 16 : 8
                    color: pic.visible ? "transparent" : Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.16)
                    clip: true
                    Image {
                        id: pic
                        anchors.fill: parent
                        source: image
                        visible: image !== "" && status === Image.Ready
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(64, 64)
                        asynchronous: true
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: !pic.visible
                        text: glyph !== "" ? glyph : "notifications"
                        color: root.theme.accent
                        font {
                            family: "Material Symbols Outlined"
                            pixelSize: 17
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Text {
                            Layout.fillWidth: !tile.isGroup
                            Layout.maximumWidth: tile.isGroup ? tile.width - tile.indent - 190 : -1
                            text: tile.n.summary
                            color: root.theme.fg
                            elide: Text.ElideRight
                            font {
                                family: root.theme.font
                                pixelSize: 13
                                weight: Font.DemiBold
                            }
                        }
                        // How many are in the group
                        Rectangle {
                            visible: tile.isGroup
                            implicitWidth: countText.implicitWidth + 12
                            implicitHeight: 17
                            radius: 9
                            color: Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.18)
                            Text {
                                id: countText
                                anchors.centerIn: parent
                                text: tile.isGroup ? tile.modelData.items.length : ""
                                color: root.theme.accent
                                font {
                                    family: root.theme.font
                                    pixelSize: 10
                                    weight: Font.Bold
                                }
                            }
                        }
                        Item {
                            visible: tile.isGroup
                            Layout.fillWidth: true
                        }
                        // Group: open / close arrow (before the time, so time and × line up with single ones)
                        Text {
                            visible: tile.isGroup
                            text: "expand_more"
                            color: root.theme.fg1
                            rotation: tile.isGroup && tile.modelData.expanded ? 180 : 0
                            Behavior on rotation {
                                NumberAnimation {
                                    duration: 150
                                    easing.type: Easing.OutCubic
                                }
                            }
                            font {
                                family: "Material Symbols Outlined"
                                pixelSize: 17
                            }
                        }
                        Text {
                            text: root.ago(tile.n)
                            color: root.theme.fg1
                            font {
                                family: root.theme.font
                                pixelSize: 11
                            }
                        }
                        // Dismiss: the whole group, or just this one
                        Text {
                            text: "close"
                            color: closeMouse.containsMouse ? root.theme.fg : root.theme.fg1
                            font {
                                family: "Material Symbols Outlined"
                                pixelSize: 15
                            }
                            MouseArea {
                                id: closeMouse
                                anchors.fill: parent
                                anchors.margins: -4
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: tile.isGroup ? tile.modelData.items.slice().forEach(x => root.notifications.dismiss(x)) : root.notifications.dismiss(tile.n)
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: tile.n.body
                        textFormat: Text.StyledText
                        color: root.theme.fg1
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font {
                            family: root.theme.font
                            pixelSize: 11
                        }
                    }
                    Text {
                        // group: which app, and that the newest is shown
                        text: (tile.n.appName || "") + (tile.isGroup ? "  ·  latest of " + tile.modelData.items.length : "")
                        color: root.theme.fg1
                        opacity: 0.8
                        font {
                            family: root.theme.font
                            pixelSize: 10
                        }
                    }
                }
            }
        }
    }
}
