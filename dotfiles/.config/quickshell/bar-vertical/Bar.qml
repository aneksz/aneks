// Bar.qml
// The floating bar, down the left or right edge, or along the top or bottom
// (edge: "left" | "right" | "top" | "bottom", set by bar-switch.sh through
// BAR_EDGE). The modules keep the same order on every edge. Start: launcher, workspaces, clock.
// Middle: media. End: system stats, tray, status icons.
// Hovering or clicking an icon grows its card out of the bar. The cards live
// in their own window (windows/CardWindow.qml) so this one never changes size:
// resizing it made Hyprland re-lay out every window, which shook the bar.
//
// Mouse on bar icons: hover = peek at the card, click = pin it open,
// middle-click = quick action (mute, play/pause, Bluetooth on/off),
// scroll = volume / next-previous track.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.Polkit
import "modules"

PanelWindow {
    id: bar

    property var theme
    property var stats                   // services/Stats.qml
    property var network                 // services/Network.qml
    property var media                   // services/Media.qml
    property var weather                 // services/Weather.qml
    property var notifications           // services/Notifications.qml
    property var toggles                 // services/Toggles.qml
    property var morph                   // CardMorph inside windows/CardWindow.qml
    property var capture                 // services/Capture.qml
    property var timer                   // services/TimerService.qml (bar2's countdown)
    property var repo                    // services/Repo.qml
    property var peripherals             // services/Peripherals.qml (mouse + keyboard battery)
    property string edge: "left"         // "left", "right", "top" or "bottom"
    readonly property bool horizontal: edge === "top" || edge === "bottom"
    readonly property bool farSide: edge === "right" || edge === "bottom"   // away from the screen's top-left
    readonly property Item background: bg

    // ── Drag to move ────────────────────────────────────────────
    // Hold on an empty part of the bar and drag it towards another edge of
    // the screen. Ghost bars (drawn by CardWindow) show the edges it can go
    // to; let go near one to move the bar there (bar-switch.sh, which
    // remembers it), anywhere else to leave it where it is.
    property bool docking: false
    property string dockTarget: ""        // the edge it'd go to if let go now, or ""
    // Over an empty workspace Hyprland can take the pointer away from the bar
    // mid-drag. Then CardWindow (full screen while docking) carries on: it
    // follows the pointer (dockHover), and letting go or clicking near an
    // edge moves the bar (dockDrop); anywhere else cancels (dockCancel).
    function dockHover(sx, sy) { if (docking) dockTarget = dockTargetAt(sx, sy); }
    // Once the bar's lost the pointer, letting go can't be heard (Qt only
    // tells the window that saw the press), so resting on a lit ghost for a
    // moment drops it there instead; passing over one on the way doesn't
    property bool dockHandedOver: false
    Timer {
        id: dwellTimer
        interval: 450
        onTriggered: if (bar.docking && bar.dockHandedOver && bar.dockTarget !== "") bar.dockDrop()
    }
    onDockTargetChanged: if (dockHandedOver && dockTarget !== "") dwellTimer.restart(); else dwellTimer.stop()
    onDockingChanged: if (!docking) { dockHandedOver = false; dwellTimer.stop(); }
    function dockDrop() { finishDock(docking ? dockTarget : ""); }
    function dockCancel() { finishDock(""); }
    function finishDock(t) {
        docking = false;
        dockTarget = "";
        if (t !== "")
            Quickshell.execDetached(["setsid", "-f", "bash", Quickshell.env("HOME") + "/.config/quickshell/bar-switch.sh",
                                     ({ left: "bar-vertical", right: "bar-right", top: "bar-top", bottom: "bar-bottom" })[t]]);
    }
    // never left half-way: a drag that goes nowhere for 10 s is dropped
    Timer { interval: 10000; running: bar.docking; onTriggered: bar.dockCancel() }
    // the pointer in screen coordinates: the bar's window starts at the
    // screen's top-left, except on the right (or bottom) edge
    function screenPoint(wx, wy) {
        const w = screen ? screen.width : 1920, h = screen ? screen.height : 1080;
        return Qt.point(edge === "right" ? w - width + wx : wx, edge === "bottom" ? h - height + wy : wy);
    }
    function dockTargetAt(sx, sy) {
        const w = screen ? screen.width : 1920, h = screen ? screen.height : 1080;
        const zone = Math.min(220, Math.min(w, h) * 0.2);
        // how close to each edge; the closest one in reach wins
        const near = { left: sx, right: w - sx, top: sy, bottom: h - sy };
        let best = "", bestD = zone;
        for (const e of ["left", "right", "top", "bottom"]) {
            if (e !== edge && near[e] < bestD) { bestD = near[e]; best = e; }
        }
        return best;
    }

    // Size and shape come from the control centre's Bar tab (BarSettings)
    property var settings: null
    readonly property int gap: settings ? settings.gap : 10              // distance from the screen edges
    readonly property int barWidth: settings ? settings.thickness : 42   // thickness, whichever way the bar runs

    // A top or bottom bar's ends line up with the windows' sides. Hyprland
    // puts windows its outer gap (general:gaps_out) in from the screen's
    // sides; the scrolling layout adds the inner gap (gaps_in) round each
    // column too. Read at start; the bar's own gap until then, or if
    // Hyprland can't be asked.
    property int windowGapLeft: gap
    property int windowGapRight: gap
    function gapNumbers(json) {
        try {
            const o = JSON.parse(json);
            // "css": "top right bottom left" (or "custom", or one "int" for
            // all, depending on the Hyprland version)
            const raw = String(o.css ?? o.custom ?? o.int ?? "").trim();
            return raw === "" ? [] : raw.split(/\s+/).filter(v => /^\d+(\.\d+)?$/.test(v)).map(Number);
        } catch (e) {
            return [];
        }
    }
    Process {
        running: true
        // three answers, one per line
        command: ["sh", "-c", "for o in general:gaps_out general:gaps_in general:layout; do hyprctl getoption $o -j | tr -d '\\n'; echo; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                const out = bar.gapNumbers(lines[0] || "");
                if (out.length === 0) return;
                let left = out.length > 3 ? out[3] : out.length > 1 ? out[1] : out[0];
                let right = out.length > 1 ? out[1] : out[0];
                let layout = "";
                try { layout = String(JSON.parse(lines[2] || "{}").str ?? ""); } catch (e) {}
                if (layout === "scrolling") {
                    const inner = bar.gapNumbers(lines[1] || "");
                    if (inner.length > 0) {
                        left += inner.length > 3 ? inner[3] : inner.length > 1 ? inner[1] : inner[0];
                        right += inner.length > 1 ? inner[1] : inner[0];
                    }
                }
                bar.windowGapLeft = left;
                bar.windowGapRight = right;
            }
        }
    }
    function shows(id) {
        return !settings || settings.shows(id);
    }

    WlrLayershell.namespace: "bar-vertical"
    anchors {
        top: edge !== "bottom"
        bottom: edge !== "top"
        left: edge !== "right"
        right: edge !== "left"
    }
    implicitWidth: horizontal ? 0 : barWidth + gap
    implicitHeight: horizontal ? barWidth + gap : 0
    // Bar tab "Reserve space" off: windows go right up to (under) the bar
    exclusiveZone: !settings || settings.reserve ? barWidth + gap / 2 : 0
    color: "transparent"

    // ── Audio / Bluetooth state ─────────────────────────────────
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker {
        objects: [bar.sink]
    }
    readonly property int volume: sink && sink.audio ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool muted: sink && sink.audio ? sink.audio.muted : true

    // Volume pop-up: grows out of the volume icon on any change (keys, apps,
    // pavucontrol...), but not while its own card is open or at startup
    property bool audioReady: false
    Timer {
        interval: 2000
        running: true
        onTriggered: bar.audioReady = true
    }
    function flashVolume() {
        if (!audioReady || !morph || morph.kind === "volume")
            return;
        morph.flash(volCell, {
            icon: bar.muted ? "volume_off" : bar.volume > 50 ? "volume_up" : bar.volume > 0 ? "volume_down" : "volume_mute",
            label: bar.muted ? "Muted" : bar.volume + "%",
            level: bar.volume / 100,
            lit: !bar.muted
        });
    }
    onVolumeChanged: flashVolume()
    onMutedChanged: flashVolume()

    // Polkit agent (as bar2 is): pkexec and anything else asking for admin
    // rights gets bar2's password card, grown out of the updates icon.
    // Only one agent can run, so whichever bar is running answers.
    PolkitAgent {
        id: polkit
        onIsActiveChanged: {
            if (!bar.morph)
                return;
            bar.morph.polkit = polkit;
            if (isActive)
                bar.morph.show("auth", updatesCell, true);
            else if (bar.morph.kind === "auth") {
                bar.morph.polkit = null;     // finished: nothing left to cancel
                bar.morph.close();
            }
        }
    }

    // Song changes: a now-playing card grows out of the media section (or the
    // logo when media is hidden), unless the media card is already open
    Connections {
        target: bar.notifications
        function onSongChanged() {
            if (!bar.morph || bar.morph.kind === "media")
                return;
            const at = mediaCell.visible && mediaCell.fits ? mediaCell : logoCell;
            bar.morph.flash(at, {}, 4000, "nowplaying");
        }
    }

    // Caps Lock pop-up. Hyprland calls this on the key; the LED is read a
    // moment later so the pop-up shows the real state, not a guess.
    IpcHandler {
        target: "caps_osd"
        function toggle(): void {
            capsRead.running = true;
        }
    }
    Process {
        id: capsRead
        command: ["sh", "-c", "sleep 0.06; cat /sys/class/leds/*::capslock/brightness 2>/dev/null | grep -qv '^0$' && echo on || echo off"]
        stdout: StdioCollector {
            onStreamFinished: {
                const on = text.trim() === "on";
                bar.morph.flash(logoCell, {
                    icon: "keyboard_capslock",
                    label: on ? "Caps Lock on" : "Caps Lock off",
                    level: -1,
                    lit: on
                }, 1200);
            }
        }
    }

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool btOn: adapter ? adapter.enabled : false
    readonly property int btConnected: Bluetooth.devices.values.filter(d => d.connected).length
    // The connected device lowest on battery, if it's 20% or under (ring on
    // the Bluetooth icon); null otherwise
    readonly property var btLow: {
        const low = Bluetooth.devices.values.filter(d => d.connected && d.batteryAvailable && d.battery <= 0.2)
            .sort((a, b) => a.battery - b.battery);
        return low.length > 0 ? low[0] : null;
    }
    // Tell once when a device goes low (again the next time, once it's been charged)
    property var btWarned: ({})
    onBtLowChanged: {
        const w = Object.assign({}, btWarned);
        for (const d of Bluetooth.devices.values) {
            if (!d.connected || !d.batteryAvailable)
                continue;
            if (d.battery <= 0.2 && !w[d.address]) {
                w[d.address] = true;
                Quickshell.execDetached(["notify-send", "-a", "Bluetooth", "-i", "battery-low",
                    (d.name || "Bluetooth device") + " is low", Math.round(d.battery * 100) + "% battery left"]);
            } else if (d.battery > 0.2) {
                delete w[d.address];
            }
        }
        btWarned = w;
    }

    function run(cmd) {
        Quickshell.execDetached(cmd);
    }

    // Keybind: qs ipc -p ~/.config/quickshell/bar-vertical call controlcentre toggle
    //          (or "open notifications", "open weather", ...)
    IpcHandler {
        target: "controlcentre"
        function toggle(): void {
            morph.openControl("home", controlCell);
        }
        function open(tab: string): void {
            if (!(morph.pinned && morph.kind === "control") || morph.controlTab !== tab)
                morph.openControl(tab || "home", controlCell);
        }
    }

    // Capture (screenshots + recording), for keybinds through bar-call.sh:
    //   bar-call.sh capture toggle            the capture card
    //   bar-call.sh capture shot region       screen | region | window
    //   bar-call.sh capture edit region       the same, opened in satty
    //   bar-call.sh capture record screen     start (screen | region | window), or stop
    //   bar-call.sh capture stop
    IpcHandler {
        target: "capture"
        function toggle(): void { morph.toggle("capture", captureCell); }
        function shot(mode: string): void { bar.capture.screenshot(mode || "screen", false, 0); }
        function edit(mode: string): void { bar.capture.screenshot(mode || "region", true, 0); }
        function record(mode: string): void { bar.capture.toggleRecording(mode || "screen"); }
        function stop(): void { bar.capture.stop(); }
    }

    // Keybind: qs ipc -p ~/.config/quickshell/bar-vertical call launcher toggle
    IpcHandler {
        target: "launcher"
        function toggle(): void {
            morph.toggle("launcher", logoCell);
        }
    }

    // Keybind (SUPER+P): bar-call.sh power toggle
    IpcHandler {
        target: "power"
        function toggle(): void {
            morph.toggle("power", controlCell);
        }
    }

    // Timer (SUPER+T opens it): same functions as bar2's "timer" target
    //   bar-call.sh timer start 25   -> 25 minute timer
    readonly property Item timerAnchor: timer && timer.active ? timerCell : clockCell
    IpcHandler {
        target: "timer"
        function open(): void {
            if (!(morph.pinned && morph.kind === "timer"))
                morph.toggle("timer", bar.timerAnchor);
        }
        function toggle(): void {
            morph.toggle("timer", bar.timerAnchor);
        }
        function start(minutes: int): void {
            bar.timer.start(minutes * 60);
        }
        function pause(): void {
            bar.timer.toggle();
        }
        function cancel(): void {
            bar.timer.cancel();
        }
    }

    // Same targets as bar2, so keybinds work whichever bar is running
    IpcHandler {
        target: "bluetooth"
        function open(): void {
            if (!(morph.pinned && morph.kind === "bluetooth"))
                morph.toggle("bluetooth", btCell);
        }
        function toggle(): void {
            morph.toggle("bluetooth", btCell);
        }
    }

    // Keybind: qs ipc -p ~/.config/quickshell/bar-vertical call clipboard toggle
    // Opens the control centre's Clipboard tab (closes it if that's showing)
    IpcHandler {
        target: "clipboard"
        function toggle(): void {
            if (morph.kind === "control" && morph.controlTab === "clipboard")
                morph.close();
            else
                morph.openControl("clipboard", controlCell);
        }
    }

    // Hook a bar icon up to its card
    function peek(cell, kind) {
        cell.hovered ? morph.hoverIn(kind, cell) : morph.hoverOut(cell);
    }
    function gib(v) {
        return v === null || v === undefined ? "--" : (v >= 100 ? Math.round(v) : v.toFixed(1)) + "G";
    }

    // ── Background ──────────────────────────────────────────────
    Rectangle {
        id: bg
        // the gap is on the screen-edge side, so on the right / bottom the
        // bar starts at its window's left / top
        // (top / bottom bar: the ends sit where the windows' sides do)
        x: bar.edge === "right" ? 0 : bar.horizontal ? bar.windowGapLeft : bar.gap
        y: bar.edge === "bottom" ? 0 : bar.gap
        width: bar.horizontal ? parent.width - bar.windowGapLeft - bar.windowGapRight : bar.barWidth
        height: bar.horizontal ? bar.barWidth : parent.height - bar.gap * 2
        radius: bar.settings ? bar.settings.radius : 16
        color: Qt.alpha(bar.theme.bg, bar.settings ? bar.settings.bgOpacity : 1)
        border.width: bar.settings && bar.settings.outline ? 1 : 0
        border.color: Qt.alpha(bar.theme.accent, 0.55)

        // first child, so the modules on top keep their own clicks: this
        // only gets presses on the bar's empty space
        MouseArea {
            id: dockDrag
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            preventStealing: true
            cursorShape: bar.docking ? Qt.ClosedHandCursor : Qt.ArrowCursor
            property real sx: 0
            property real sy: 0
            // the drag starts after a short hold or a small move, while the
            // pointer's still on the bar (the bar's only ~42 px thick, and
            // over an empty workspace leaving it can lose the pointer)
            Timer { id: holdTimer; interval: 320; onTriggered: bar.docking = true }
            onPressed: e => { sx = e.x; sy = e.y; holdTimer.restart(); }
            onPositionChanged: e => {
                // the press keeps the pointer even outside the bar (usually),
                // so this follows it across the screen (window coordinates)
                const w = mapToItem(null, e.x, e.y);
                const p = bar.screenPoint(w.x, w.y);
                if (!bar.docking && Math.hypot(e.x - sx, e.y - sy) > 10)
                    bar.docking = true;
                if (bar.docking)
                    bar.dockTarget = bar.dockTargetAt(p.x, p.y);
            }
            onReleased: e => {
                holdTimer.stop();
                if (!bar.docking) return;
                // When Hyprland takes the pointer away mid-drag (over an empty
                // workspace), Qt sends a pretend release right where the
                // pointer left: still on the bar, with no edge chosen. A real
                // release happens out where you dragged to. So a release on the
                // bar with nothing chosen keeps the drag going, and CardWindow
                // (now taking the whole screen) finishes it: let go or click
                // near an edge to move the bar, anywhere else to cancel.
                const onBar = e.x >= -2 && e.y >= -2 && e.x <= width + 2 && e.y <= height + 2;
                if (onBar && bar.dockTarget === "") {
                    bar.dockHandedOver = true;      // from here: rest on a ghost to drop
                    return;
                }
                bar.finishDock(bar.dockTarget);
            }
            // the pointer was taken away mid-drag: CardWindow carries on
            // (see dockHover); a plain press that never became a drag just ends
            onCanceled: {
                holdTimer.stop();
                if (!bar.docking) bar.dockTarget = "";
            }
        }

        // ── Start (top of the side bar, left of the top bar) ───
        Line {
            id: top
            horizontal: bar.horizontal
            x: bar.horizontal ? 6 : (parent.width - width) / 2
            y: bar.horizontal ? (parent.height - height) / 2 : 6
            spacing: 6

            BarCell {
                id: logoCell
                visible: bar.shows("logo")
                theme: bar.theme
                inline: bar.horizontal
                icon: ""                       // NixOS logo (Nerd Font)
                iconFont: "JetBrainsMono Nerd Font"
                iconSize: 20
                tone: bar.theme.accent
                active: morph?.kind === "launcher"
                onClicked: morph.toggle("launcher", logoCell)
                onRightClicked: morph.openControl("home", logoCell)
            }

            Workspaces {
                visible: bar.shows("workspaces")
                theme: bar.theme
                horizontal: bar.horizontal
                monitor: Hyprland.monitorFor(bar.screen)
                onPeek: (dot, id, on) => on ? bar.morph.hoverIn("workspace", dot, id) : bar.morph.hoverOut(dot)
            }

            Clock {
                id: clockCell
                visible: bar.shows("clock")
                theme: bar.theme
                horizontal: bar.horizontal
                active: morph?.kind === "calendar"
                onHoveredChanged: bar.peek(clockCell, "calendar")
                onClicked: morph.toggle("calendar", clockCell)
            }

            // Current weather (like the Island bar's), once the forecast has
            // loaded. Hover shows the 3-day card; click opens the control
            // centre's Weather tab.
            BarCell {
                id: weatherCell
                visible: bar.shows("weather") && !!(bar.weather && bar.weather.ready)
                theme: bar.theme
                inline: bar.horizontal
                icon: bar.weather ? bar.weather.icon : "cloud"
                value: bar.weather ? bar.weather.temp + "°" : ""
                tone: bar.theme.accent
                readonly property bool tabOpen: morph?.kind === "control" && morph?.controlTab === "weather"
                active: tabOpen || morph?.kind === "weather"
                onHoveredChanged: bar.peek(weatherCell, "weather")
                onClicked: tabOpen ? morph.close() : morph.openControl("weather", weatherCell)
            }

            // Countdown, only while a timer exists. Click opens the panel (or
            // dismisses a finished timer), middle-click pauses, scroll adds or
            // removes a minute.
            BarCell {
                id: timerCell
                visible: !!(bar.timer && bar.timer.active)
                theme: bar.theme
                inline: bar.horizontal
                readonly property int secsLeft: bar.timer ? bar.timer.remaining : 0
                icon: bar.timer && bar.timer.finished ? "alarm" : bar.timer && bar.timer.running ? "timer" : "timer_pause"
                tone: bar.timer && (bar.timer.finished || bar.timer.warning) ? bar.theme.error : bar.theme.accent
                // fits the narrow bar: "4:59", "24:59", then "1h05"
                value: secsLeft >= 3600 ? Math.floor(secsLeft / 3600) + "h" + String(Math.floor(secsLeft % 3600 / 60)).padStart(2, "0") : Math.floor(secsLeft / 60) + ":" + String(secsLeft % 60).padStart(2, "0")
                active: morph?.kind === "timer"
                onClicked: bar.timer.finished ? bar.timer.cancel() : morph.toggle("timer", timerCell)
                onMiddleClicked: bar.timer.toggle()
                onScrolled: d => bar.timer.adjust(d * 60)
            }

            WindowTitle {
                allowed: bar.shows("title")
                theme: bar.theme
                horizontal: bar.horizontal
                maxLength: bar.horizontal ? 260 : 150
            }
        }

        // ── Middle ──────────────────────────────────────────────
        // The space between the two ends; media sits in its middle
        Item {
            id: middle
            x: bar.horizontal ? top.x + top.width + 8 : 8
            y: bar.horizontal ? 8 : top.y + top.height + 8
            width: bar.horizontal ? bottomColumn.x - 8 - x : parent.width - 16
            height: bar.horizontal ? parent.height - 16 : bottomColumn.y - 8 - y
        }
        // Where the media sits. Side bar: the middle space minus the cat's
        // spot at its bottom, so she's not squeezed out by the media
        Item {
            id: mediaArea
            readonly property real catSpace: !bar.horizontal && catLoader.item ? catLoader.item.implicitHeight + 8 : 0
            x: middle.x
            y: middle.y
            width: middle.width
            height: Math.max(0, middle.height - catSpace)
        }
        MediaCell {
            id: mediaCell
            allowed: bar.shows("media")
            waveAllowed: !bar.settings || bar.settings.visualiser
            anchors.centerIn: mediaArea
            horizontal: bar.horizontal
            // top bar: fade out rather than overlap when the space runs out
            // (narrow screen, long window title)
            readonly property bool fits: !bar.horizontal || middle.width >= implicitWidth
            opacity: fits ? 1 : 0
            enabled: fits
            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                }
            }
            titleLength: bar.horizontal ? Math.max(0, Math.min(300, middle.width - 90)) : Math.max(0, Math.min(170, mediaArea.height - mediaCell.chrome - 4))
            theme: bar.theme
            media: bar.media
            active: morph?.kind === "media"
            onHoveredChanged: bar.peek(mediaCell, "media")
            onClicked: morph.toggle("media", mediaCell)
            onMiddleClicked: bar.media.toggle()
        }

        // ── Cat (Meowarchy, meow/) ────────────────────────────────
        // Top bar: at the right end of the middle space, walking along it.
        // Side bar: sitting at the bottom of the middle space, her bowl
        // under her (the plugin's own upright layout); that spot is kept
        // free for her, with the media centred above it. She steps out of
        // view only when there really is no room.
        // a notification pops up: she meows at it
        Connections {
            target: bar.notifications
            function onArrived(n) { if (catLoader.item && catLoader.visible) catLoader.item.notified(); }
        }
        Loader {
            id: catLoader
            active: bar.shows("cat")
            source: "meow/src/PetWidget.qml"
            x: bar.horizontal ? middle.x + middle.width - width : (parent.width - width) / 2
            y: bar.horizontal ? (parent.height - height) / 2 : middle.y + middle.height - height
            readonly property bool mediaShown: mediaCell.fits && mediaCell.visible
            // top bar: the gap beside the centred media; side bar: her
            // reserved spot (see mediaArea), as long as the media still fits
            // (side bar: the media's title is kept short enough to leave
            // her spot free, so only the bar's own height matters)
            readonly property real room: bar.horizontal
                ? (middle.width - (mediaShown ? mediaCell.implicitWidth : 0)) / 2 - 8
                : middle.height - (mediaShown ? mediaCell.chrome + 8 : 0)
            readonly property bool fits: !!item && room >= (bar.horizontal ? item.implicitWidth : item.implicitHeight)
            visible: fits
            onLoaded: {
                item.vertical = Qt.binding(() => !bar.horizontal);
                item.barSize = Qt.binding(() => bar.barWidth);
                item.morph = Qt.binding(() => bar.morph);
            }
        }

        // ── End (bottom of the side bar, right of the top bar) ──
        Line {
            id: bottomColumn
            horizontal: bar.horizontal
            x: bar.horizontal ? parent.width - width - 6 : (parent.width - width) / 2
            y: bar.horizontal ? (parent.height - height) / 2 : parent.height - height - 6
            spacing: 6

            // System stats: all four share one card
            Line {
                horizontal: bar.horizontal
                spacing: 0

                BarCell {
                    id: cpuCell
                    visible: bar.shows("cpu")
                    theme: bar.theme
                    inline: bar.horizontal
                    icon: "memory"
                    value: bar.stats.cpu === null ? "--" : bar.stats.cpu + "%"
                    tone: bar.stats.cpu >= 85 ? bar.theme.error : bar.theme.fg1
                    active: morph?.kind === "system" && morph.target === cpuCell
                    onHoveredChanged: bar.peek(cpuCell, "system")
                    onClicked: morph.toggle("system", cpuCell)
                }
                BarCell {
                    id: gpuCell
                    visible: bar.shows("gpu")
                    theme: bar.theme
                    inline: bar.horizontal
                    icon: "thermostat"
                    value: bar.stats.gpuTemp === null ? "--" : bar.stats.gpuTemp + "°"
                    tone: bar.stats.gpuTemp >= 80 ? bar.theme.error : bar.theme.fg1
                    active: morph?.kind === "system" && morph.target === gpuCell
                    onHoveredChanged: bar.peek(gpuCell, "system")
                    onClicked: morph.toggle("system", gpuCell)
                }
                BarCell {
                    id: ramCell
                    visible: bar.shows("ram")
                    theme: bar.theme
                    inline: bar.horizontal
                    icon: "memory_alt"
                    value: bar.gib(bar.stats.ram)
                    tone: bar.stats.ramPercent >= 90 ? bar.theme.error : bar.theme.fg1
                    active: morph?.kind === "system" && morph.target === ramCell
                    onHoveredChanged: bar.peek(ramCell, "system")
                    onClicked: morph.toggle("system", ramCell)
                }
                BarCell {
                    id: diskCell
                    visible: bar.shows("disk")
                    theme: bar.theme
                    inline: bar.horizontal
                    icon: "hard_drive"
                    value: bar.stats.home ? bar.gib(bar.stats.home[0]) : "--"   // free space
                    active: morph?.kind === "system" && morph.target === diskCell
                    onHoveredChanged: bar.peek(diskCell, "system")
                    onClicked: morph.toggle("system", diskCell)
                    onMiddleClicked: Qt.openUrlExternally("file://" + Quickshell.env("HOME"))
                }
            }

            Rectangle {
                width: bar.horizontal ? 1 : 18
                height: bar.horizontal ? 18 : 1
                color: bar.theme.inactive
                opacity: 0.4
                // only after a group that has something in it
                visible: bar.shows("cpu") || bar.shows("gpu") || bar.shows("ram") || bar.shows("disk")
            }

            Tray {
                allowed: bar.shows("tray")
                theme: bar.theme
                window: bar
                morph: bar.morph
                horizontal: bar.horizontal
            }

            // Tools: panels ported from bar2
            Line {
                horizontal: bar.horizontal
                spacing: 0

                BarCell {
                    id: updatesCell
                    visible: bar.shows("updates")
                    theme: bar.theme
                    inline: bar.horizontal
                    icon: "autorenew"
                    // dot: a rebuild changed the kernel or NVIDIA driver, reboot to finish
                    badge: bar.repo.rebootNeeded
                    value: bar.repo.updates > 0 ? String(bar.repo.updates) : ""
                    tone: bar.repo.updates > 0 ? bar.theme.accent : bar.theme.fg1
                    active: morph?.kind === "updates"
                    onClicked: morph.toggle("updates", updatesCell)
                }
                BarCell {
                    id: gitCell
                    visible: bar.shows("git")
                    theme: bar.theme
                    inline: bar.horizontal
                    icon: "commit"
                    value: bar.repo.gitChanges > 0 ? String(bar.repo.gitChanges) : bar.repo.gitAhead > 0 ? "↑" + bar.repo.gitAhead : ""
                    tone: bar.repo.gitChanges > 0 || bar.repo.gitAhead > 0 ? bar.theme.accent : bar.theme.fg1
                    active: morph?.kind === "git"
                    onClicked: morph.toggle("git", gitCell)
                }
                BarCell {
                    id: batteryCell
                    visible: bar.shows("battery")
                    theme: bar.theme
                    inline: bar.horizontal
                    // the device lowest on battery: its icon and level; a ring
                    // at that level once it's down to 20%
                    readonly property var dev: bar.peripherals ? bar.peripherals.lowest : null
                    icon: dev && dev.kind === "keyboard" ? "keyboard" : "mouse"
                    value: dev ? String(Math.round(dev.percent * 100)) : ""
                    dim: !dev
                    tone: bar.peripherals && bar.peripherals.low ? (dev.percent <= 0.1 ? bar.theme.error : bar.theme.warning) : bar.theme.fg1
                    ring: bar.peripherals && bar.peripherals.low ? dev.percent : -1
                    ringColor: dev && dev.percent <= 0.1 ? bar.theme.error : bar.theme.warning
                    active: morph?.kind === "battery"
                    onHoveredChanged: bar.peek(batteryCell, "battery")
                    onClicked: morph.toggle("battery", batteryCell)
                }
                // Screenshots + recording. While recording: red, with the time;
                // a click stops it (right-click still opens the card)
                BarCell {
                    id: captureCell
                    readonly property bool rec: !!bar.capture && bar.capture.recording
                    visible: bar.shows("capture") || rec
                    theme: bar.theme
                    inline: bar.horizontal
                    icon: rec ? "stop_circle" : "screenshot_region"
                    value: rec ? bar.capture.elapsedText : ""
                    tone: rec ? bar.theme.error : bar.theme.fg1
                    active: morph?.kind === "capture"
                    onClicked: rec ? bar.capture.stop() : morph.toggle("capture", captureCell)
                    onRightClicked: morph.toggle("capture", captureCell)
                }
            }

            Rectangle {
                width: bar.horizontal ? 1 : 18
                height: bar.horizontal ? 18 : 1
                color: bar.theme.inactive
                opacity: 0.4
                // only after a group that has something in it
                visible: bar.shows("tray") || bar.shows("updates") || bar.shows("git") || bar.shows("battery") || bar.shows("capture")
            }

            // Status
            Line {
                horizontal: bar.horizontal
                spacing: 0

                BarCell {
                    id: netCell
                    visible: bar.shows("network")
                    theme: bar.theme
                    inline: bar.horizontal
                    icon: bar.network.icon
                    value: bar.network.connected ? (bar.network.type === "wifi" ? bar.network.signal + "%" : "") : "off"   // wired: icon only
                    dim: !bar.network.connected
                    tone: bar.network.vpn ? bar.theme.accent : bar.theme.fg1
                    active: morph?.kind === "network"
                    onHoveredChanged: bar.peek(netCell, "network")
                    onClicked: morph.toggle("network", netCell)
                }
                BarCell {
                    id: btCell
                    visible: bar.shows("bluetooth")
                    theme: bar.theme
                    inline: bar.horizontal
                    icon: !bar.btOn ? "bluetooth_disabled" : bar.btConnected > 0 ? "bluetooth_connected" : "bluetooth"
                    value: bar.btOn && bar.btConnected > 0 ? String(bar.btConnected) : ""
                    dim: !bar.btOn
                    // a device at 20% or under: a ring at its level
                    ring: bar.btLow ? bar.btLow.battery : -1
                    ringColor: bar.btLow && bar.btLow.battery <= 0.1 ? bar.theme.error : bar.theme.warning
                    active: morph?.kind === "bluetooth"
                    onHoveredChanged: bar.peek(btCell, "bluetooth")
                    onClicked: morph.toggle("bluetooth", btCell)
                    onMiddleClicked: if (bar.adapter)
                        bar.adapter.enabled = !bar.adapter.enabled
                }
                BarCell {
                    id: volCell
                    visible: bar.shows("volume")
                    theme: bar.theme
                    inline: bar.horizontal
                    icon: bar.muted ? "volume_off" : bar.volume > 50 ? "volume_up" : bar.volume > 0 ? "volume_down" : "volume_mute"
                    value: bar.muted ? "mute" : bar.volume + ""
                    dim: bar.muted
                    active: morph?.kind === "volume"
                    onHoveredChanged: bar.peek(volCell, "volume")
                    onClicked: morph.toggle("volume", volCell)
                    onMiddleClicked: if (bar.sink && bar.sink.audio)
                        bar.sink.audio.muted = !bar.sink.audio.muted
                    onScrolled: d => {
                        if (bar.sink && bar.sink.audio)
                            bar.sink.audio.volume = Math.max(0, Math.min(1, bar.sink.audio.volume + d * 0.05));
                    }
                }
                BarCell {
                    id: bellCell
                    visible: bar.shows("notifications")
                    theme: bar.theme
                    inline: bar.horizontal
                    icon: bar.notifications.dnd ? "notifications_off" : "notifications"
                    value: bar.notifications.history.length > 0 ? String(bar.notifications.history.length) : ""
                    tone: bar.notifications.history.length > 0 ? bar.theme.accent : bar.theme.fg1
                    dim: bar.notifications.dnd
                    active: morph?.kind === "control" && morph.target === bellCell
                    onClicked: morph.openControl("notifications", bellCell)
                    onMiddleClicked: bar.notifications.dnd = !bar.notifications.dnd
                }
                BarCell {
                    id: controlCell
                    theme: bar.theme
                    inline: bar.horizontal
                    icon: "tune"
                    active: morph?.kind === "control" && morph.target === controlCell
                    onClicked: morph.openControl("home", controlCell)
                }
            }
        }
    }
}
