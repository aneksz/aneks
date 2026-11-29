// cards/LauncherCard.qml
// App launcher that grows out of the NixOS logo. Apps come from Quickshell's
// DesktopEntries, which reads every XDG data folder (NixOS profiles and
// Flatpak included). Search matches name starts, word starts and acronyms
// ("vsc" → VSCodium), the same scoring as bar2's launcher. Start with "="
// for a calculator; Enter copies the result.
//
// Keys: type to search · ↑/↓ choose · Enter launch · Esc close
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

FocusScope {
    id: root
    property var theme
    signal done()                        // launched something: close the card

    implicitWidth: 440
    implicitHeight: 470
    focus: true

    property string query: ""
    property int selected: 0
    readonly property bool calcMode: query.trim().startsWith("=")

    readonly property var apps: DesktopEntries.applications.values
        .filter(a => !a.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    // ── Calculator (from bar2) ──────────────────────────────────
    function evaluate(expr) {
        if (expr === "")
            return "";
        try {
            if (!/^[0-9+\-*/%^().\s]+$/.test(expr))
                return "invalid";
            const v = Function("return (" + expr.replace(/\^/g, "**") + ")")();
            if (typeof v !== "number" || !isFinite(v))
                return "error";
            return parseFloat(v.toPrecision(12)).toString();
        } catch (e) {
            return "error";
        }
    }
    readonly property string calcResult: calcMode ? evaluate(query.trim().slice(1).trim()) : ""

    // ── Search (scoring from bar2) ──────────────────────────────
    function scoreName(name, lower, tokens) {
        if (lower === "")
            return 1;
        if (name.indexOf(lower) === 0)
            return 100;
        const words = name.split(/[\s\-_.]+/).filter(w => w.length > 0);
        if (tokens.every(t => words.some(w => w.indexOf(t) === 0)))
            return 75;
        if (tokens.length === 1 && words.map(w => w[0]).join("").indexOf(lower) === 0)
            return 60;
        if (name.indexOf(lower) !== -1)
            return 50;
        return 0;
    }

    readonly property var results: {
        if (calcMode)
            return [];
        const lower = query.trim().toLowerCase();
        const tokens = lower.split(/\s+/).filter(t => t.length > 0);
        const scored = [];
        for (const a of apps) {
            let s = scoreName(a.name.toLowerCase(), lower, tokens);
            // Generic name and keywords count, but less than the name itself
            if (s === 0 && lower !== "") {
                const extra = ((a.genericName || "") + " " + (a.keywords || []).join(" ")).toLowerCase();
                if (extra.indexOf(lower) !== -1)
                    s = 30;
            }
            if (s > 0)
                scored.push({ app: a, score: s });
        }
        scored.sort((x, y) => (y.score - x.score) || x.app.name.localeCompare(y.app.name));
        return scored.map(r => r.app);
    }
    onResultsChanged: selected = 0

    function launch(i) {
        if (calcMode) {
            if (calcResult !== "" && calcResult !== "invalid" && calcResult !== "error") {
                Quickshell.execDetached(["wl-copy", calcResult]);
                done();
            }
            return;
        }
        const app = results[i];
        if (!app)
            return;
        app.execute();
        done();
    }

    Component.onCompleted: Qt.callLater(() => input.forceActiveFocus())

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        // Search field
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 46
            radius: 14
            color: root.theme.surfaceAlt
            border.width: input.activeFocus ? 1 : 0
            border.color: Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.6)

            RowLayout {
                anchors { fill: parent; leftMargin: 14; rightMargin: 14 }
                spacing: 10
                Text {
                    text: root.calcMode ? "calculate" : "search"
                    color: root.theme.accent
                    font { family: "Material Symbols Outlined"; pixelSize: 20 }
                }
                TextInput {
                    id: input
                    Layout.fillWidth: true
                    focus: true
                    color: root.theme.fg
                    selectionColor: Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.35)
                    font { family: root.theme.font; pixelSize: 15 }
                    clip: true
                    onTextChanged: root.query = text
                    onAccepted: root.launch(root.selected)
                    Keys.onDownPressed: root.selected = Math.min(root.selected + 1, list.count - 1)
                    Keys.onUpPressed: root.selected = Math.max(root.selected - 1, 0)
                    Keys.onTabPressed: root.selected = (root.selected + 1) % Math.max(1, list.count)

                    Text {
                        visible: input.text === ""
                        text: "Search apps, or = for a calculator"
                        color: root.theme.fg1
                        opacity: 0.6   // "inactive" can match the field's colour in some themes
                        font: input.font
                    }
                }
                Text {
                    visible: !root.calcMode
                    text: root.results.length
                    color: root.theme.fg1
                    opacity: 0.6   // "inactive" can match the field's colour in some themes
                    font { family: root.theme.font; pixelSize: 11; features: { "tnum": 1 } }
                }
            }
        }

        // Calculator result
        Rectangle {
            Layout.fillWidth: true
            visible: root.calcMode
            implicitHeight: 90
            radius: 14
            color: root.theme.surfaceAlt
            Column {
                anchors.centerIn: parent
                spacing: 4
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.calcResult === "" ? "Type an expression" : "= " + root.calcResult
                    color: root.calcResult === "invalid" || root.calcResult === "error" ? root.theme.error : root.theme.fg
                    font { family: root.theme.font; pixelSize: 26; weight: Font.DemiBold; features: { "tnum": 1 } }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Enter copies the result"
                    color: root.theme.fg1
                    opacity: 0.6   // "inactive" can match the field's colour in some themes
                    font { family: root.theme.font; pixelSize: 11 }
                }
            }
        }

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.calcMode
            clip: true
            model: root.results
            currentIndex: root.selected
            spacing: 2
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 120
            onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

            delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property bool current: index === root.selected
                width: ListView.view.width
                height: 48
                radius: 12
                color: current ? Qt.rgba(root.theme.accent.r, root.theme.accent.g, root.theme.accent.b, 0.18)
                     : rowMouse.containsMouse ? root.theme.surfaceAlt : "transparent"
                Behavior on color { ColorAnimation { duration: 100 } }

                // Thin accent strip marks the selected row
                Rectangle {
                    visible: current
                    width: 3
                    height: parent.height - 18
                    radius: 2
                    anchors { left: parent.left; leftMargin: 3; verticalCenter: parent.verticalCenter }
                    color: root.theme.accent
                }

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 12
                    IconImage {
                        implicitSize: 30
                        source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                        asynchronous: true
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            Layout.fillWidth: true
                            text: modelData.name
                            color: root.theme.fg   // accent can be a mid-grey (Graphite, Solitude): too faint on the highlight
                            elide: Text.ElideRight
                            font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            text: modelData.comment || modelData.genericName || ""
                            color: root.theme.fg1
                            elide: Text.ElideRight
                            font { family: root.theme.font; pixelSize: 11 }
                        }
                    }
                }
                MouseArea {
                    id: rowMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.selected = index
                    onClicked: root.launch(index)
                }
            }
        }

        Text {
            visible: !root.calcMode && root.results.length === 0
            Layout.alignment: Qt.AlignHCenter
            text: "No apps match \"" + root.query + "\""
            color: root.theme.fg1
            font { family: root.theme.font; pixelSize: 12 }
        }
    }
}
