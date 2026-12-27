// cards/WebAppsPage.qml
// Control centre "Web apps" tab: make, open and remove web apps (sites in
// their own windows) without the terminal. Runs the `webapp` command from
// nixos/modules/webapps.nix, and lists what it made by reading its launcher
// entries (~/.local/share/applications/webapp-*.desktop).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

ColumnLayout {
    id: root
    property var theme
    property int pageHeight: 520

    height: pageHeight
    spacing: 12

    readonly property color faint: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.06)
    readonly property string home: Quickshell.env("HOME")
    readonly property string iconDir: home + "/.local/share/icons/hicolor/256x256/apps/"

    property var apps: []                // [{ id, name, url }]
    property string status: ""           // last add/remove result
    property bool statusBad: false
    property bool busy: false
    property string confirmId: ""        // the one whose Remove was pressed once

    function refresh() { lister.running = false; lister.running = true; }

    function add() {
        const name = nameField.text.trim(), url = urlField.text.trim(), icon = iconField.text.trim();
        if (name === "" || url === "") {
            status = "Give it a name and an address";
            statusBad = true;
            return;
        }
        busy = true;
        status = "Adding " + name + "…";
        statusBad = false;
        runner.command = ["webapp", "add", name, url].concat(icon !== "" ? [icon] : []);
        runner.action = "add";
        runner.running = true;
    }
    function remove(app) {
        if (confirmId !== app.id) {      // first click asks
            confirmId = app.id;
            return;
        }
        confirmId = "";
        runner.command = ["webapp", "remove", app.name];
        runner.action = "remove";
        runner.running = true;
    }
    function open(app) {
        Quickshell.execDetached(["webapp", "open", app.url]);
    }

    onVisibleChanged: if (visible) { refresh(); confirmId = ""; Qt.callLater(() => nameField.focusInput()); }
    Component.onCompleted: { refresh(); Qt.callLater(() => nameField.focusInput()); }

    // name<TAB>url<TAB>id for each web app, sorted by name
    Process {
        id: lister
        command: ["sh", "-c", 'for f in "$HOME"/.local/share/applications/webapp-*.desktop; do [ -e "$f" ] || continue; '
            + 'n=$(sed -n "s/^Name=//p" "$f"); u=$(sed -n "s/^Comment=Web app: //p" "$f"); '
            + 'printf "%s\\t%s\\t%s\\n" "$n" "$u" "$(basename "$f" .desktop)"; done | sort -f']
        stdout: StdioCollector {
            onStreamFinished: root.apps = text.split("\n").filter(l => l !== "").map(l => {
                const p = l.split("\t");
                return { name: p[0], url: p[1] || "", id: p[2] || "" };
            })
        }
    }
    Process {
        id: runner
        property string action: ""
        stdout: StdioCollector { id: runOut }
        stderr: StdioCollector { id: runErr }
        onExited: code => {
            root.busy = false;
            if (code === 0) {
                root.status = action === "add" ? "Added " + nameField.text.trim() + ": it's in your launcher" : "Removed";
                root.statusBad = false;
                if (action === "add") { nameField.text = ""; urlField.text = ""; iconField.text = ""; nameField.focusInput(); }
            } else {
                const msg = (runErr.text || runOut.text).trim().split("\n").pop();
                root.status = msg !== "" ? msg : (code === 127 ? "The webapp command isn't installed yet (rebuild NixOS)" : "That didn't work");
                root.statusBad = true;
            }
            root.refresh();
        }
    }

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: "language"
        title: "Web apps"
        subtitle: root.apps.length === 0 ? "Sites in their own windows" : root.apps.length + (root.apps.length === 1 ? " web app" : " web apps")
    }

    // ── New web app ──
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: form.implicitHeight + 24
        radius: 14
        color: root.theme.surfaceAlt

        ColumnLayout {
            id: form
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 12 }
            spacing: 8

            RowLayout {
                spacing: 8
                Text { text: "add_circle"; color: root.theme.fg1; font { family: "Material Symbols Outlined"; pixelSize: 18 } }
                Text {
                    Layout.fillWidth: true
                    text: "New web app"
                    color: root.theme.fg
                    font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
                }
            }
            Field { id: nameField; Layout.fillWidth: true; placeholder: "Name, e.g. YouTube Music"; next: urlField }
            Field { id: urlField; Layout.fillWidth: true; placeholder: "Address, e.g. music.youtube.com"; next: iconField }
            Field { id: iconField; Layout.fillWidth: true; placeholder: "Icon image URL or file (optional: the site's own icon otherwise)"; onSubmitted: root.add() }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text {
                    Layout.fillWidth: true
                    text: root.status
                    color: root.statusBad ? root.theme.error : root.theme.fg1
                    elide: Text.ElideRight
                    font { family: root.theme.font; pixelSize: 11 }
                }
                Rectangle {
                    implicitWidth: addText.implicitWidth + 32
                    implicitHeight: 34
                    radius: 17
                    color: root.busy ? root.faint : addMouse.containsMouse ? Qt.lighter(root.theme.accent, 1.08) : root.theme.accent
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Text {
                        id: addText
                        anchors.centerIn: parent
                        text: root.busy ? "Adding…" : "Add"
                        color: root.busy ? root.theme.fg1 : root.theme.bg
                        font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: addMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !root.busy
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.add()
                    }
                }
            }
        }
    }

    // ── Yours ──
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 14
        color: root.theme.surfaceAlt

        Text {
            anchors.centerIn: parent
            visible: root.apps.length === 0
            width: parent.width - 40
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: "No web apps yet. Add one above and it appears in your app launcher, in its own window with no tabs or address bar."
            color: root.theme.fg1
            font { family: root.theme.font; pixelSize: 12 }
        }

        ListView {
            anchors { fill: parent; margins: 8 }
            clip: true
            spacing: 4
            model: root.apps
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                id: row
                required property var modelData
                width: ListView.view.width
                height: 52
                radius: 10
                color: rowMouse.containsMouse ? root.faint : "transparent"
                Behavior on color { ColorAnimation { duration: 120 } }

                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.open(row.modelData)
                }

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 8 }
                    spacing: 12

                    Item {
                        implicitWidth: 30
                        implicitHeight: 30
                        Image {
                            id: appIcon
                            anchors.fill: parent
                            source: "file://" + root.iconDir + row.modelData.id + ".png"
                            sourceSize: Qt.size(60, 60)
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            cache: false
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: appIcon.status !== Image.Ready
                            text: "public"
                            color: root.theme.fg1
                            font { family: "Material Symbols Outlined"; pixelSize: 24 }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.name
                            color: root.theme.fg
                            elide: Text.ElideRight
                            font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: row.modelData.url.replace(/^https?:\/\//, "")
                            color: root.theme.fg1
                            elide: Text.ElideRight
                            font { family: root.theme.font; pixelSize: 11 }
                        }
                    }
                    RoundButton {
                        icon: "open_in_new"
                        onClicked: root.open(row.modelData)
                    }
                    // first click: "Remove?" in red; second click removes
                    Rectangle {
                        readonly property bool asking: root.confirmId === row.modelData.id
                        implicitWidth: asking ? askText.implicitWidth + 24 : 32
                        implicitHeight: 32
                        radius: 16
                        color: asking ? root.theme.error : binMouse.containsMouse ? Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.12) : root.faint
                        Behavior on implicitWidth { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Text {
                            id: askText
                            anchors.centerIn: parent
                            visible: parent.asking
                            text: "Remove?"
                            color: root.theme.bg
                            font { family: root.theme.font; pixelSize: 11; weight: Font.DemiBold }
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: !parent.asking
                            text: "delete"
                            color: root.theme.fg1
                            font { family: "Material Symbols Outlined"; pixelSize: 17 }
                        }
                        MouseArea {
                            id: binMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.remove(row.modelData)
                        }
                    }
                }
            }
        }
    }

    // ── Pieces ─────────────────────────────────────────────────

    // A one-line text box; Enter (or Tab) moves to `next`, or submits
    component Field: Rectangle {
        id: field
        property alias text: input.text
        property string placeholder: ""
        property Item next: null
        signal submitted()
        function focusInput() { input.forceActiveFocus(); }
        implicitHeight: 36
        radius: 10
        color: root.theme.bg
        border.width: 1
        border.color: input.activeFocus ? Qt.alpha(root.theme.accent, 0.7) : Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.08)
        Behavior on border.color { ColorAnimation { duration: 120 } }

        TextInput {
            id: input
            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 12 }
            color: root.theme.fg
            selectionColor: Qt.alpha(root.theme.accent, 0.35)
            clip: true
            font { family: root.theme.font; pixelSize: 13 }
            onAccepted: field.next ? field.next.focusInput() : field.submitted()
            Keys.onTabPressed: field.next ? field.next.focusInput() : field.submitted()

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                visible: input.text === ""
                text: field.placeholder
                color: root.theme.fg1
                elide: Text.ElideRight
                font: input.font
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.IBeamCursor
            onPressed: mouse => { input.forceActiveFocus(); mouse.accepted = false; }
        }
    }

    component RoundButton: Rectangle {
        id: rb
        property string icon
        signal clicked()
        implicitWidth: 32
        implicitHeight: 32
        radius: 16
        color: rbMouse.containsMouse ? Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.12) : root.faint
        Behavior on color { ColorAnimation { duration: 120 } }
        Text {
            anchors.centerIn: parent
            text: rb.icon
            color: root.theme.fg1
            font { family: "Material Symbols Outlined"; pixelSize: 17 }
        }
        MouseArea {
            id: rbMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: rb.clicked()
        }
    }
}
