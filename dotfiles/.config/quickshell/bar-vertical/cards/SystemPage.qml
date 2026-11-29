// cards/SystemPage.qml
// The control centre's System tab: ring gauges for CPU, GPU and RAM, a chart
// of recent load, then GPU memory and both drives.
import QtQuick
import QtQuick.Layouts
import Quickshell

ColumnLayout {
    id: root
    property var theme
    property var stats                  // services/Stats.qml
    property int pageHeight: 520

    function num(v, unit) { return v === null || v === undefined ? "--" : v + unit; }
    function gib(v) { return v === null || v === undefined ? "--" : (v >= 100 ? Math.round(v) : v.toFixed(1)) + " G"; }

    // Second colour for the GPU line, so the two are easy to tell apart
    readonly property color gpuTone: theme.success

    width: 400
    height: pageHeight
    implicitHeight: pageHeight
    spacing: 14

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: "monitoring"
        title: "System"
        subtitle: root.stats && root.stats.host !== ""
            ? root.stats.user + "@" + root.stats.host + "  ·  up " + root.stats.uptimeText
            : "Updated every few seconds"
        extras: [
            IconButton {
                theme: root.theme
                icon: "open_in_new"
                size: 30
                onClicked: Quickshell.execDetached(["kitty", "-e", "btop"])
            }
        ]
    }

    // ── Gauges ──────────────────────────────────────────────────
    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Gauge {
            theme: root.theme
            label: "CPU"
            value: root.stats?.cpu ?? null
            detail: root.num(root.stats?.cpuTemp, "°C")
        }
        Gauge {
            theme: root.theme
            label: "GPU"
            tone: root.gpuTone
            value: root.stats?.gpu ?? null
            detail: root.num(root.stats?.gpuTemp, "°C")
        }
        Gauge {
            theme: root.theme
            label: "RAM"
            value: root.stats?.ramPercent ?? null
            detail: root.gib(root.stats?.ram) + " / " + root.gib(root.stats?.ramTotal)
        }
    }

    // ── Load over the last couple of minutes ───────────────────
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 110
        radius: 14
        color: root.theme.surfaceAlt

        RowLayout {
            id: chartHead
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
            Text {
                Layout.fillWidth: true
                text: "Load"
                color: root.theme.fg
                font { family: root.theme.font; pixelSize: 12; weight: Font.DemiBold }
            }
            Repeater {
                model: [{ name: "CPU", tone: root.theme.accent }, { name: "GPU", tone: root.gpuTone }]
                Row {
                    required property var modelData
                    spacing: 5
                    Rectangle { width: 8; height: 8; radius: 4; color: modelData.tone; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        text: modelData.name
                        color: root.theme.fg1
                        font { family: root.theme.font; pixelSize: 11 }
                    }
                }
            }
        }

        Canvas {
            id: chart
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; top: chartHead.bottom; margins: 12; topMargin: 8 }
            readonly property var cpu: root.stats ? root.stats.cpuHistory : []
            readonly property var gpu: root.stats ? root.stats.gpuHistory : []
            readonly property int slots: root.stats ? root.stats.historyLength : 40
            onCpuChanged: requestPaint()
            onGpuChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            Connections { target: root.theme; function onAccentChanged() { chart.requestPaint(); } }

            function line(ctx, data, tone) {
                if (!data || data.length < 2) return;
                const step = width / (slots - 1);
                const x0 = width - (data.length - 1) * step;
                const y = v => height - Math.max(0, Math.min(100, v)) / 100 * (height - 2) - 1;
                ctx.beginPath();
                ctx.moveTo(x0, y(data[0]));
                for (let i = 1; i < data.length; i++) {
                    // smooth curve through the midpoints
                    const px = x0 + (i - 1) * step, cx = x0 + i * step;
                    ctx.quadraticCurveTo(px, y(data[i - 1]), (px + cx) / 2, (y(data[i - 1]) + y(data[i])) / 2);
                }
                ctx.lineTo(width, y(data[data.length - 1]));
                ctx.strokeStyle = tone;
                ctx.lineWidth = 2;
                ctx.stroke();
                // soft fill underneath
                ctx.lineTo(width, height);
                ctx.lineTo(x0, height);
                ctx.closePath();
                const g = ctx.createLinearGradient(0, 0, 0, height);
                g.addColorStop(0, Qt.rgba(tone.r, tone.g, tone.b, 0.28));
                g.addColorStop(1, Qt.rgba(tone.r, tone.g, tone.b, 0));
                ctx.fillStyle = g;
                ctx.fill();
            }

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                // faint guides at 25 / 50 / 75 %
                ctx.strokeStyle = Qt.rgba(root.theme.fg1.r, root.theme.fg1.g, root.theme.fg1.b, 0.08);
                ctx.lineWidth = 1;
                for (const f of [0.25, 0.5, 0.75]) {
                    ctx.beginPath();
                    ctx.moveTo(0, Math.round(height * f) + 0.5);
                    ctx.lineTo(width, Math.round(height * f) + 0.5);
                    ctx.stroke();
                }
                line(ctx, gpu, root.gpuTone);
                line(ctx, cpu, root.theme.accent);
            }
        }
    }

    // ── Memory and drives ───────────────────────────────────────
    Column {
        Layout.fillWidth: true
        spacing: 14

        Meter {
            theme: root.theme
            icon: "developer_board"
            label: "GPU memory"
            value: root.stats?.gpuMem === null || root.stats?.gpuMem === undefined ? "--"
                 : (root.stats.gpuMem / 1024).toFixed(1) + " / " + (root.stats.gpuMemTotal / 1024).toFixed(1) + " G"
            fraction: root.stats?.gpuMemTotal ? root.stats.gpuMem / root.stats.gpuMemTotal : 0
        }
        Meter {
            theme: root.theme
            icon: "home"
            label: "Home"
            value: root.stats?.home ? root.gib(root.stats.home[0]) + " free of " + root.gib(root.stats.home[1]) : "--"
            fraction: root.stats?.home ? 1 - root.stats.home[0] / root.stats.home[1] : 0
        }
        Meter {
            theme: root.theme
            visible: !!root.stats?.data
            icon: "hard_drive"
            label: "Data"
            value: root.stats?.data ? root.gib(root.stats.data[0]) + " free of " + root.gib(root.stats.data[1]) : "--"
            fraction: root.stats?.data ? 1 - root.stats.data[0] / root.stats.data[1] : 0
        }
    }

    // Ring gauge: percentage in the middle, label and detail underneath
    component Gauge: Rectangle {
        id: g
        property var theme
        property string label
        property var value: null          // 0-100 or null
        property string detail: ""
        property color tone: (value ?? 0) >= 85 ? theme.error : theme.accent
        readonly property real frac: Math.max(0, Math.min(1, (value ?? 0) / 100))

        Layout.fillWidth: true
        implicitHeight: 150
        radius: 14
        color: theme.surfaceAlt

        Item {
            id: ring
            width: 84
            height: 84
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 12 }

            property real shown: g.frac
            Behavior on shown { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
            onShownChanged: arc.requestPaint()

            Canvas {
                id: arc
                anchors.fill: parent
                Connections { target: g; function onToneChanged() { arc.requestPaint(); } }
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const r = width / 2 - 5, start = Math.PI * 0.75, sweep = Math.PI * 1.5;
                    ctx.lineCap = "round";
                    ctx.lineWidth = 8;
                    ctx.strokeStyle = Qt.lighter(g.theme.surfaceAlt, 1.45);
                    ctx.beginPath();
                    ctx.arc(width / 2, height / 2, r, start, start + sweep);
                    ctx.stroke();
                    if (ring.shown > 0.005) {
                        ctx.strokeStyle = g.tone;
                        ctx.beginPath();
                        ctx.arc(width / 2, height / 2, r, start, start + sweep * ring.shown);
                        ctx.stroke();
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                text: g.value === null || g.value === undefined ? "--" : Math.round(g.value) + "%"
                color: g.theme.fg
                font { family: g.theme.font; pixelSize: 20; bold: true; features: { "tnum": 1 } }
            }
        }
        Column {
            anchors { horizontalCenter: parent.horizontalCenter; top: ring.bottom; topMargin: 2 }
            spacing: 1
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: g.label
                color: g.theme.fg
                font { family: g.theme.font; pixelSize: 12; weight: Font.DemiBold }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: g.detail
                color: g.theme.fg1
                font { family: g.theme.font; pixelSize: 11; features: { "tnum": 1 } }
            }
        }
    }
}
