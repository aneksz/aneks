// cards/BluetoothCard.qml
// Adapter on/off, paired devices and nearby devices (same behaviour as
// bar2's BluetoothModule). While the card is open and Bluetooth is on it
// scans for new devices; click a nearby device to pair (it is trusted and
// connected straight after), click a paired one to connect or disconnect.
// A bin icon appears on hover to forget a paired device.
import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth

ColumnLayout {
    id: root
    property var theme

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter ? adapter.enabled : false
    readonly property bool scanning: adapter ? adapter.discovering : false
    readonly property var allDevices: Bluetooth.devices.values

    // Devices without a real name show up as their address, hide those
    function hasName(d) {
        const n = d.name || d.deviceName || "";
        return n.length > 0
            && !/^([0-9A-F]{2}[:-]){5}[0-9A-F]{2}$/i.test(n)   // a bare address
            && !/_[0-9A-F]{6,}$/i.test(n)   // model code + hex ID (DV2_80646F3E1EF2)
            && !/_$/.test(n);   // cut-off names (TUYA_)
    }

    readonly property var devices: allDevices
        .filter(d => d.paired || d.bonded || d.connected)
        .sort((a, b) => (b.connected - a.connected) || (a.name || "").localeCompare(b.name || ""))
    readonly property var nearbyAll: allDevices
        .filter(d => !(d.paired || d.bonded || d.connected) && hasName(d))
        .sort((a, b) => (a.name || "").localeCompare(b.name || ""))
    readonly property var nearby: showAll ? nearbyAll : nearbyAll.filter(d => isCommon(d))
    readonly property int hiddenCount: nearbyAll.length - nearbyAll.filter(d => isCommon(d)).length

    // Nearby devices that are rarely yours to pair: computers, printers and
    // devices that report no type (mostly neighbours'). "Show all" reveals them.
    property bool showAll: false
    function isCommon(d) {
        const i = (d.icon || "").toLowerCase();
        return i.length > 0 && !i.startsWith("computer") && !i.startsWith("printer");
    }
    readonly property int connectedCount: devices.filter(d => d.connected).length

    // Scan while the card is open (cards are created on open, destroyed on
    // close). Scanning pauses while a device connects or pairs: some USB
    // adapters (Realtek RTL8761) time out and reset when asked to do both.
    function updateScan() { if (adapter) adapter.discovering = on && busyAddress === ""; }
    Component.onCompleted: updateScan()
    Component.onDestruction: if (adapter && adapter.discovering) adapter.discovering = false
    onOnChanged: updateScan()
    onAdapterChanged: updateScan()

    // Device the user just asked to connect/pair, for the "Connecting…" label
    property string busyAddress: ""
    Timer { id: busyTimeout; interval: 15000; onTriggered: root.busyAddress = "" }
    onBusyAddressChanged: busyAddress === "" ? resumeScan.restart() : updateScan()
    Timer { id: resumeScan; interval: 2000; onTriggered: root.updateScan() }

    // After pairing, connect the profiles (audio etc.). Pairing already opens
    // a bare link, so `connected` is true by then, but connect() is still
    // needed or AirPods get no audio output and drop off. Kept here, not
    // on the row: the Nearby row disappears as soon as the device pairs.
    property var pairing: null
    Connections {
        target: root.pairing
        function onPairedChanged() { if (root.pairing && root.pairing.paired) { root.pairing.connect(); root.pairing = null; } }
    }

    function activate(d) {
        if (!d) return;
        busyAddress = d.address;
        busyTimeout.restart();
        if (d.connected) d.disconnect();
        else if (d.paired || d.bonded) d.connect();
        else { d.trusted = true; pairing = d; d.pair(); }   // connects once paired (see pairing)
    }

    function iconFor(d) {
        const i = (d.icon || "").toLowerCase();
        if ((d.name || "").toLowerCase().includes("airpods")) return "󱡏";
        if (i.includes("headset") || i.includes("headphone")) return "headphones";
        if (i.includes("audio") || i.includes("speaker")) return "speaker";
        if (i.includes("mouse")) return "mouse";
        if (i.includes("keyboard")) return "keyboard";
        if (i.includes("phone")) return "smartphone";
        if (i.includes("gaming") || i.includes("joystick")) return "sports_esports";
        if (i.includes("computer")) return "computer";
        if (i.includes("video") || i.includes("display")) return "tv";
        return "bluetooth";
    }

    function statusFor(d) {
        if (d.pairing) return "Pairing…";
        if (busyAddress === d.address && !d.connected) return (d.paired || d.bonded) ? "Connecting…" : "Pairing…";
        if (d.connected) return "Connected";
        return (d.paired || d.bonded) ? "Paired" : "Click to pair";
    }

    spacing: 14
    width: 300

    Header {
        theme: root.theme
        Layout.fillWidth: true
        icon: root.on ? "bluetooth" : "bluetooth_disabled"
        tone: root.on ? root.theme.accent : root.theme.inactive
        title: "Bluetooth"
        subtitle: !root.adapter ? "No adapter" : !root.on ? "Off"
                : root.connectedCount + " connected" + (root.scanning ? "  ·  scanning…" : "")
        extras: [
            Toggle {
                theme: root.theme
                checked: root.on
                onToggled: if (root.adapter) root.adapter.enabled = !root.adapter.enabled
            }
        ]
    }

    // ── Paired ──
    SectionLabel { text: "Paired"; visible: root.on && root.devices.length > 0 }
    Text {
        visible: root.on && root.devices.length === 0
        text: "No paired devices"
        color: root.theme.fg1
        font { family: root.theme.font; pixelSize: 12 }
    }
    Column {
        Layout.fillWidth: true
        visible: root.on && root.devices.length > 0
        spacing: 4
        Repeater {
            model: root.devices
            DeviceRow { required property var modelData; device: modelData; width: parent.width }
        }
    }

    // ── Nearby ──
    SectionLabel { text: "Nearby"; visible: root.on }
    Text {
        visible: root.on && root.nearby.length === 0
        text: root.scanning ? "Looking for devices…" : "No devices found"
        color: root.theme.fg1
        font { family: root.theme.font; pixelSize: 12 }
    }
    Flickable {
        id: nearbyList
        Layout.fillWidth: true
        // Show up to 5 rows, scroll for the rest
        Layout.preferredHeight: Math.min(nearbyCol.implicitHeight, 5 * 48)
        visible: root.on && root.nearby.length > 0
        contentHeight: nearbyCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: nearbyCol
            width: nearbyList.width
            spacing: 4
            Repeater {
                model: root.nearby
                DeviceRow { required property var modelData; device: modelData; width: nearbyCol.width }
            }
        }
    }
    Text {
        visible: root.on && root.hiddenCount > 0
        text: root.showAll ? "Hide computers and printers" : "Show all (" + root.hiddenCount + " more)"
        color: showAllMouse.containsMouse ? root.theme.accent : root.theme.fg1
        font { family: root.theme.font; pixelSize: 11 }
        Layout.leftMargin: 10
        MouseArea {
            id: showAllMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.showAll = !root.showAll
        }
    }

    component SectionLabel: Text {
        color: root.theme.fg1
        font { family: root.theme.font; pixelSize: 11; weight: Font.DemiBold; letterSpacing: 1 }
        Layout.bottomMargin: -8
    }

    component DeviceRow: Rectangle {
        id: row
        property var device
        readonly property bool known: device && (device.paired || device.bonded)

        height: 44
        radius: 12
        color: devMouse.containsMouse ? root.theme.surfaceAlt : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }

        Connections {
            target: row.device
            function onConnectedChanged() { if (root.busyAddress === row.device.address) root.busyAddress = ""; }
        }

        MouseArea {
            id: devMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.activate(row.device)
        }

        RowLayout {
            anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
            spacing: 10

            Text {
                Layout.preferredWidth: 22          // same column width for every glyph
                horizontalAlignment: Text.AlignHCenter
                text: root.iconFor(row.device)
                color: row.device.connected ? root.theme.accent : root.theme.fg1
                font {
                    family: text.codePointAt(0) >= 0xF0000 ? root.theme.font : "Material Symbols Outlined"
                    pixelSize: 20
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    Layout.fillWidth: true
                    text: row.device.name || row.device.address
                    color: root.theme.fg
                    elide: Text.ElideRight
                    font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold }
                }
                Text {
                    text: root.statusFor(row.device)
                    color: row.device.connected ? root.theme.accent : root.theme.fg1
                    font { family: root.theme.font; pixelSize: 11 }
                }
            }
            // Battery: a level glyph and the percentage, amber when low, red
            // when it's nearly out
            Row {
                visible: row.device.connected && row.device.batteryAvailable
                spacing: 3
                readonly property real level: row.device.battery
                readonly property color tone: level <= 0.15 ? root.theme.error : level <= 0.3 ? root.theme.warning : root.theme.fg1
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    // battery_0_bar … battery_6_bar, battery_full
                    text: parent.level >= 0.95 ? "battery_full" : "battery_" + Math.max(0, Math.min(6, Math.round(parent.level * 7 - 0.5))) + "_bar"
                    rotation: 90
                    color: parent.tone
                    font { family: "Material Symbols Outlined"; pixelSize: 17 }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Math.round(parent.level * 100) + "%"
                    color: parent.tone
                    font { family: root.theme.font; pixelSize: 12; features: { "tnum": 1 } }
                }
            }
            // Forget (paired devices, on hover)
            MouseArea {
                id: forgetBtn
                visible: row.known && (devMouse.containsMouse || forgetBtn.containsMouse)
                Layout.preferredWidth: 22
                Layout.preferredHeight: 22
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: row.device.forget()
                Text {
                    anchors.centerIn: parent
                    text: "delete"
                    color: forgetBtn.containsMouse ? root.theme.error : root.theme.fg1
                    font { family: "Material Symbols Outlined"; pixelSize: 17 }
                }
            }
        }
    }
}
