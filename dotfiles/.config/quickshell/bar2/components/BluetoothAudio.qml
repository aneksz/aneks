// components/BluetoothAudio.qml
// Makes sure Bluetooth headphones get their audio connection.
//
// When AirPods reconnect on their own (out of the case), or after a dongle
// reset, BlueZ can bring up only the bare link: the device reads as
// "Connected" but PipeWire never gets an audio output for it. Two seconds
// after a paired audio device connects, this asks BlueZ to connect its
// profiles too (harmless if they're already up).
// Same file in the new bar (bar-vertical/services/BluetoothAudio.qml); keep them in step.
import QtQuick
import Quickshell.Bluetooth

Item {
    id: root
    visible: false

    function isAudio(d) {
        const i = (d.icon || "").toLowerCase();
        const n = (d.name || "").toLowerCase();
        return i.includes("audio") || i.includes("headset") || i.includes("headphone")
            || n.includes("airpods") || n.includes("buds");
    }

    property var pending: []
    function queue(d) {
        if (!d || !d.connected || !d.paired || !isAudio(d)) return;
        if (pending.indexOf(d) < 0) pending = pending.concat([d]);
        kick.restart();
    }

    Timer {
        id: kick
        interval: 2000
        onTriggered: {
            for (const d of root.pending)
                if (d && d.connected) d.connect();
            root.pending = [];
        }
    }

    Instantiator {
        model: Bluetooth.devices
        delegate: Connections {
            required property var modelData
            target: modelData
            function onConnectedChanged() { root.queue(modelData); }
        }
    }
}
