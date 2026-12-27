// cards/ControlCentre.qml
// Everything in one panel: tabs down the left, the chosen page on the right.
// Home has your profile, now playing, quick toggles, clock and weather and
// the power buttons; the other tabs are the full versions of the bar cards.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import "ported"

RowLayout {
    id: root

    property var theme
    property var stats
    property var network
    property var media
    property var weather
    property var notifications
    property var toggles
    property var barSettings             // the Bar tab (services/BarSettings.qml)

    property string tab: "home"
    property string edge: "left"         // which edge this bar is on, for the Bar layout switch
    signal openCard(string kind)     // asks the morph to swap to one of the bar's own cards
    signal closeRequested()          // asks the morph to close (e.g. after copying from the clipboard)

    readonly property var tabs: [
        {
            id: "home",
            icon: "home",
            label: "Home"
        },
        {
            id: "media",
            icon: "music_note",
            label: "Media"
        },
        {
            id: "audio",
            icon: "volume_up",
            label: "Audio"
        },
        {
            id: "bluetooth",
            icon: "bluetooth",
            label: "Bluetooth"
        },
        {
            id: "system",
            icon: "monitoring",
            label: "System"
        },
        {
            id: "display",
            icon: "brightness_6",
            label: "Display"
        },
        {
            id: "weather",
            icon: "partly_cloudy_day",
            label: "Weather"
        },
        {
            id: "calendar",
            icon: "calendar_month",
            label: "Calendar"
        },
        {
            id: "themes",
            icon: "palette",
            label: "Themes"
        },
        {
            id: "wallpapers",
            icon: "wallpaper",
            label: "Wallpapers"
        },
        {
            id: "clipboard",
            icon: "content_paste",
            label: "Clipboard"
        },
        {
            id: "notifications",
            icon: "notifications",
            label: "Notifications"
        },
        {
            id: "webapps",
            icon: "language",
            label: "Web apps"
        },
        {
            id: "bar",
            icon: "dock_to_right",
            label: "Bar"
        }
    ]

    readonly property int pageWidth: 400
    readonly property int pageHeight: 520

    spacing: 14

    // ── Tab rail ────────────────────────────────────────────────
    Rectangle {
        id: rail
        Layout.fillHeight: true
        // Never shorter than the tabs at their tightest spacing
        Layout.minimumHeight: root.tabs.length * 38 + (root.tabs.length - 1) * 4 + 12
        implicitWidth: 48
        radius: 14
        color: root.theme.surfaceAlt

        // Tabs spread evenly down the whole rail (4 px apart at the least)
        Column {
            anchors {
                top: parent.top
                topMargin: 6
                horizontalCenter: parent.horizontalCenter
            }
            spacing: Math.max(4, (rail.height - 12 - root.tabs.length * 38) / Math.max(1, root.tabs.length - 1))

            Repeater {
                model: root.tabs
                Rectangle {
                    required property var modelData
                    readonly property bool current: root.tab === modelData.id
                    width: 38
                    height: 38
                    radius: 11
                    color: current ? root.theme.accent : tabMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.3) : "transparent"
                    Behavior on color {
                        ColorAnimation {
                            duration: 120
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: modelData.icon
                        color: parent.current ? root.theme.bg : root.theme.fg1
                        font {
                            family: "Material Symbols Outlined"
                            pixelSize: 19
                        }
                    }
                    // Unread dot on the notifications tab
                    Rectangle {
                        visible: modelData.id === "notifications" && root.notifications.history.length > 0 && !parent.current
                        width: 7
                        height: 7
                        radius: 4
                        color: root.theme.error
                        anchors {
                            top: parent.top
                            right: parent.right
                            margins: 7
                        }
                    }
                    MouseArea {
                        id: tabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.tab = modelData.id
                    }
                }
            }
        }
    }

    // ── Page ────────────────────────────────────────────────────
    Item {
        implicitWidth: root.pageWidth
        implicitHeight: root.pageHeight

        Loader {
            id: page
            anchors {
                left: parent.left
                top: parent.top
            }
            width: root.pageWidth
            sourceComponent: ({
                    home: homePage,
                    media: mediaPage,
                    audio: audioPage,
                    bluetooth: bluetoothPage,
                    system: systemPage,
                    display: displayPage,
                    weather: weatherPage,
                    calendar: calendarPage,
                    themes: themesPage,
                    wallpapers: wallpapersPage,
                    clipboard: clipboardPage,
                    notifications: notificationsPage,
                    bar: barPage,
                    webapps: webAppsPage
                })[root.tab]

            onLoaded: {
                item.opacity = 0;
                fadeIn.restart();
            }
            NumberAnimation {
                id: fadeIn
                target: page.item
                property: "opacity"
                to: 1
                duration: 160
            }
        }
    }

    Component {
        id: webAppsPage
        // Make, open and remove web apps (nixos/modules/webapps.nix)
        WebAppsPage {
            theme: root.theme
            width: root.pageWidth
            pageHeight: root.pageHeight
        }
    }
    Component {
        id: barPage
        // The bar's size, look and modules (services/BarSettings.qml)
        BarPage {
            theme: root.theme
            settings: root.barSettings
            width: root.pageWidth
            pageHeight: root.pageHeight
        }
    }
    Component {
        id: mediaPage
        MediaPage {
            theme: root.theme
            media: root.media
            width: root.pageWidth
            pageHeight: root.pageHeight
        }
    }
    Component {
        id: audioPage
        AudioPage {
            theme: root.theme
            width: root.pageWidth
            pageHeight: root.pageHeight
        }
    }
    Component {
        id: bluetoothPage
        BluetoothCard {
            theme: root.theme
            width: root.pageWidth
        }
    }
    Component {
        id: systemPage
        SystemPage {
            theme: root.theme
            stats: root.stats
            width: root.pageWidth
            pageHeight: root.pageHeight
        }
    }
    Component {
        id: weatherPage
        WeatherPage {
            theme: root.theme
            weather: root.weather
            width: root.pageWidth
            pageHeight: root.pageHeight
        }
    }
    Component {
        id: calendarPage
        CalendarPage {
            theme: root.theme
            width: root.pageWidth
            pageHeight: root.pageHeight
        }
    }
    Component {
        id: themesPage
        ThemesCard {
            theme: root.theme
            width: root.pageWidth
            listHeight: 460
        }
    }
    Component {
        id: wallpapersPage
        WallpapersCard {
            theme: root.theme
            width: root.pageWidth
            listHeight: 380
        }
    }
    Component {
        id: displayPage
        // Monitor brightness, contrast and modes (was its own bar cell)
        DisplayPage {
            theme: root.theme
            width: root.pageWidth
            pageHeight: root.pageHeight
        }
    }
    Component {
        id: clipboardPage
        // Clipboard history (was its own bar cell). It hides itself after
        // copying or on Esc; close the control centre instead, but only while
        // it's actually showing (it can read as hidden for a moment when the
        // card starts at zero size).
        Item {
            width: root.pageWidth
            height: root.pageHeight
            ClipboardHistory {
                id: clip
                anchors.fill: parent
                pad: 0
                theme: root.theme
                onVisibleChanged: if (!visible && root.visible) {
                    visible = true;
                    root.closeRequested();
                }
                Component.onCompleted: Qt.callLater(() => clip.focusSearch())
            }
        }
    }
    Component {
        id: notificationsPage
        NotificationsCard {
            theme: root.theme
            notifications: root.notifications
            width: root.pageWidth
            listHeight: 440
            pageHeight: root.pageHeight
        }
    }

    // Big square toggle for the home page
    component QuickToggle: Rectangle {
        id: qt
        property var theme
        property string icon
        property string label
        property bool on: false
        signal clicked
        Layout.fillWidth: true
        implicitHeight: 64
        radius: 14
        color: on ? theme.accent : qtMouse.containsMouse ? Qt.lighter(theme.surfaceAlt, 1.25) : theme.surfaceAlt
        Behavior on color {
            ColorAnimation {
                duration: 150
            }
        }
        Column {
            anchors.centerIn: parent
            spacing: 4
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qt.icon
                color: qt.on ? qt.theme.bg : qt.theme.fg
                font {
                    family: "Material Symbols Outlined"
                    pixelSize: 20
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: qt.label
                color: qt.on ? qt.theme.bg : qt.theme.fg1
                font {
                    family: qt.theme.font
                    pixelSize: 11
                    weight: Font.DemiBold
                }
            }
        }
        MouseArea {
            id: qtMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: qt.clicked()
        }
    }

    // ── Home ────────────────────────────────────────────────────
    Component {
        id: homePage

        ColumnLayout {
            id: home
            spacing: 12
            // Fill the page, so the last row lines up with the bottom of the
            // tab rail; the clock and now-playing tiles take up the slack
            height: root.pageHeight

            readonly property var adapter: Bluetooth.defaultAdapter
            readonly property var sink: Pipewire.defaultAudioSink
            PwObjectTracker {
                objects: [home.sink]
            }

            // Power buttons arm on the first click and run on the second
            property string armed: ""
            Timer {
                id: disarm
                interval: 3000
                onTriggered: home.armed = ""
            }

            // Profile
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 84
                radius: 14
                color: root.theme.surfaceAlt

                RowLayout {
                    anchors {
                        fill: parent
                        margins: 14
                    }
                    spacing: 14
                    ClippingRectangle {
                        implicitWidth: 56
                        implicitHeight: 56
                        radius: 28
                        color: root.theme.bg
                        Image {
                            anchors.fill: parent
                            source: "file://" + Quickshell.env("HOME") + "/.config/quickshell/avatar.png"
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(112, 112)
                            asynchronous: true
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            text: root.stats.user || "user"
                            Layout.fillWidth: true
                            color: root.theme.fg
                            font {
                                family: root.theme.font
                                pixelSize: 17
                                bold: true
                            }
                        }
                        Text {
                            text: (root.stats.user || "user") + "@" + (root.stats.host || "host")
                            Layout.fillWidth: true
                            color: root.theme.fg1
                            font {
                                family: root.theme.font
                                pixelSize: 12
                            }
                        }
                        Text {
                            text: "Up " + root.stats.uptimeText
                            Layout.fillWidth: true
                            color: Qt.alpha(root.theme.fg1, 0.75)
                            font {
                                family: root.theme.font
                                pixelSize: 11
                            }
                        }
                    }
                }
            }

            // Clock and weather. With nothing playing it stretches into the
            // media tile's space, so the rest of today's forecast shows under
            // the clock (next 24 h, every 3 h)
            Rectangle {
                id: todayTile
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitHeight: 70
                radius: 14
                color: root.theme.surfaceAlt
                readonly property bool roomy: height >= 150 && root.weather.hours.length > 0

                SystemClock {
                    id: clock
                    precision: SystemClock.Minutes
                }

                RowLayout {
                    id: todayRow
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                        leftMargin: 16
                        rightMargin: 16
                    }
                    height: todayTile.roomy ? 76 : todayTile.height
                    spacing: 14
                    Text {
                        text: Qt.formatTime(clock.date, "hh:mm")
                        color: root.theme.accent
                        font {
                            family: root.theme.font
                            pixelSize: 28
                            weight: Font.DemiBold
                            features: {
                                "tnum": 1
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            text: Qt.formatDate(clock.date, "dddd, d MMMM")
                            color: root.theme.fg
                            font {
                                family: root.theme.font
                                pixelSize: 12
                                weight: Font.DemiBold
                            }
                        }
                        Text {
                            text: root.weather.ready ? root.weather.temp + "° · " + root.weather.description : "Weather loading…"
                            color: root.theme.fg1
                            font {
                                family: root.theme.font
                                pixelSize: 11
                            }
                        }
                    }
                    Text {
                        text: root.weather.icon
                        color: root.theme.fg1
                        font {
                            family: "Material Symbols Outlined"
                            pixelSize: 26
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.tab = "weather"
                        }
                    }
                }

                // The rest of today: a divider, then one column per 3 hours
                Item {
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: todayRow.bottom
                        bottom: parent.bottom
                        leftMargin: 16
                        rightMargin: 16
                        bottomMargin: 12
                    }
                    visible: opacity > 0
                    opacity: todayTile.roomy ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: 180 } }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Qt.rgba(root.theme.fg.r, root.theme.fg.g, root.theme.fg.b, 0.08)
                    }
                    RowLayout {
                        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: parent.bottom; topMargin: 1 }
                        spacing: 0
                        Repeater {
                            model: root.weather.hours
                            ColumnLayout {
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 4
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.time
                                    color: index === 0 ? root.theme.accent : root.theme.fg1
                                    font { family: root.theme.font; pixelSize: 11; weight: index === 0 ? Font.DemiBold : Font.Normal }
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: root.weather.iconFor(modelData.code, modelData.day)
                                    color: index === 0 ? root.theme.accent : root.theme.fg1
                                    font { family: "Material Symbols Outlined"; pixelSize: 22 }
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.temp + "°"
                                    color: root.theme.fg
                                    font { family: root.theme.font; pixelSize: 13; weight: Font.DemiBold; features: { "tnum": 1 } }
                                }
                                // chance of rain, when it's worth mentioning
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: modelData.rain >= 20 ? modelData.rain + "%" : " "
                                    color: root.theme.info !== undefined ? root.theme.info : root.theme.accent
                                    font { family: root.theme.font; pixelSize: 10 }
                                }
                            }
                        }
                    }
                }
            }

            // Now playing
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                implicitHeight: 64
                radius: 14
                color: root.theme.surfaceAlt
                visible: root.media.player !== null

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.tab = "media"
                }
                RowLayout {
                    anchors {
                        fill: parent
                        margins: 10
                    }
                    spacing: 12
                    ClippingRectangle {
                        implicitWidth: 44
                        implicitHeight: 44
                        radius: 10
                        color: root.theme.bg
                        Image {
                            anchors.fill: parent
                            source: root.media.artUrl
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            Layout.fillWidth: true
                            text: root.media.title || "Nothing playing"
                            color: root.theme.fg
                            elide: Text.ElideRight
                            font {
                                family: root.theme.font
                                pixelSize: 13
                                weight: Font.DemiBold
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.media.artist
                            color: root.theme.fg1
                            elide: Text.ElideRight
                            font {
                                family: root.theme.font
                                pixelSize: 11
                            }
                        }
                    }
                    IconButton {
                        theme: root.theme
                        filled: true
                        size: 36
                        icon: root.media.playing ? "pause" : "play_arrow"
                        onClicked: root.media.toggle()
                    }
                }
            }

            // Quick toggles
            GridLayout {
                Layout.fillWidth: true
                columns: 3
                rowSpacing: 8
                columnSpacing: 8

                QuickToggle {
                    theme: root.theme
                    icon: home.adapter && home.adapter.enabled ? "bluetooth" : "bluetooth_disabled"
                    label: "Bluetooth"
                    on: home.adapter ? home.adapter.enabled : false
                    onClicked: if (home.adapter)
                        home.adapter.enabled = !home.adapter.enabled
                }
                QuickToggle {
                    theme: root.theme
                    icon: root.notifications.dnd ? "notifications_off" : "notifications"
                    label: "Do Not Disturb"
                    on: root.notifications.dnd
                    onClicked: root.notifications.dnd = !root.notifications.dnd
                }
                QuickToggle {
                    theme: root.theme
                    icon: "nightlight"
                    label: "Night Light"
                    on: root.toggles.nightLight
                    onClicked: root.toggles.toggleNightLight()
                }
                QuickToggle {
                    theme: root.theme
                    icon: "coffee"
                    label: "Caffeine"
                    on: root.toggles.caffeine
                    onClicked: root.toggles.toggleCaffeine()
                }
                QuickToggle {
                    theme: root.theme
                    icon: home.sink && home.sink.audio && home.sink.audio.muted ? "volume_off" : "volume_up"
                    label: "Mute"
                    on: home.sink && home.sink.audio ? home.sink.audio.muted : false
                    onClicked: if (home.sink && home.sink.audio)
                        home.sink.audio.muted = !home.sink.audio.muted
                }
                QuickToggle {
                    theme: root.theme
                    icon: "vpn_lock"
                    label: root.network.vpn ? "VPN on" : "VPN off"
                    on: root.network.vpn
                    onClicked: root.openCard("network")   // the bar's network card has the VPN controls
                }
            }

            // Bar layout: Island (bar2), this bar down the side, or this bar along the top.
            // bar-switch.sh remembers the choice for next login.
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                radius: 14
                color: root.theme.surfaceAlt

                RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 14
                        rightMargin: 5
                    }
                    spacing: 8
                    Text {
                        text: root.edge === "top" ? "toolbar" : "dock_to_right"
                        color: root.theme.fg1
                        font {
                            family: "Material Symbols Outlined"
                            pixelSize: 18
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: "Bar layout"
                        color: root.theme.fg
                        font {
                            family: root.theme.font
                            pixelSize: 12
                            weight: Font.DemiBold
                        }
                    }
                    Repeater {
                        model: [
                            {
                                id: "bar2",
                                icon: "top_panel_open",
                                label: "Island"
                            },
                            {
                                id: "bar-vertical",
                                icon: "dock_to_right",
                                label: "Vertical"
                            },
                            {
                                id: "bar-top",
                                icon: "toolbar",
                                label: "Top"
                            }
                        ]
                        Rectangle {
                            required property var modelData
                            readonly property bool current: modelData.id === (root.edge === "top" ? "bar-top" : "bar-vertical")
                            implicitWidth: segRow.implicitWidth + 20
                            implicitHeight: 30
                            radius: 11
                            color: current ? root.theme.accent : segMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.3) : "transparent"
                            Behavior on color {
                                ColorAnimation {
                                    duration: 120
                                }
                            }
                            Row {
                                id: segRow
                                anchors.centerIn: parent
                                spacing: 5
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.icon
                                    color: parent.parent.current ? root.theme.bg : root.theme.fg1
                                    font {
                                        family: "Material Symbols Outlined"
                                        pixelSize: 15
                                    }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.label
                                    color: parent.parent.current ? root.theme.bg : root.theme.fg1
                                    font {
                                        family: root.theme.font
                                        pixelSize: 11
                                        weight: Font.DemiBold
                                    }
                                }
                            }
                            MouseArea {
                                id: segMouse
                                anchors.fill: parent
                                hoverEnabled: !parent.current
                                cursorShape: parent.current ? Qt.ArrowCursor : Qt.PointingHandCursor
                                onClicked: if (!parent.current)
                                    Quickshell.execDetached(["setsid", "-f", "bash", Quickshell.env("HOME") + "/.config/quickshell/bar-switch.sh", modelData.id])
                            }
                        }
                    }
                }
            }

            // Power: click once to arm (turns red), again within 3 s to run
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Repeater {
                    model: [
                        {
                            id: "lock",
                            icon: "lock",
                            label: "Lock"
                        },
                        {
                            id: "suspend",
                            icon: "bedtime",
                            label: "Sleep"
                        },
                        {
                            id: "logout",
                            icon: "logout",
                            label: "Log out"
                        },
                        {
                            id: "reboot",
                            icon: "restart_alt",
                            label: "Restart"
                        },
                        {
                            id: "poweroff",
                            icon: "power_settings_new",
                            label: "Shut down"
                        }
                    ]
                    Rectangle {
                        required property var modelData
                        readonly property bool armedHere: home.armed === modelData.id
                        Layout.fillWidth: true
                        implicitHeight: 52
                        radius: 14
                        color: armedHere ? root.theme.error : pMouse.containsMouse ? Qt.lighter(root.theme.surfaceAlt, 1.25) : root.theme.surfaceAlt
                        Behavior on color {
                            ColorAnimation {
                                duration: 150
                            }
                        }
                        Column {
                            anchors.centerIn: parent
                            spacing: 2
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.icon
                                color: armedHere ? root.theme.bg : root.theme.fg
                                font {
                                    family: "Material Symbols Outlined"
                                    pixelSize: 18
                                }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: armedHere ? "Confirm" : modelData.label
                                color: armedHere ? root.theme.bg : root.theme.fg1
                                font {
                                    family: root.theme.font
                                    pixelSize: 10
                                    weight: Font.DemiBold
                                }
                            }
                        }
                        MouseArea {
                            id: pMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.id === "lock" || parent.armedHere) {
                                    home.armed = "";
                                    root.toggles.power(modelData.id);
                                } else {
                                    home.armed = modelData.id;
                                    disarm.restart();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
