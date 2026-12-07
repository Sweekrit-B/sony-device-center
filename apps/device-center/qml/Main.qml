import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    width: 600
    height: 940
    minimumWidth: 480
    minimumHeight: 560
    visible: true
    title: controller.deviceName.length ? "Sony Device Center — " + controller.deviceName : "Sony Device Center"
    color: bg

    // ==========================================================
    // DESIGN TOKENS
    // Every color in this file comes from here. No orphan hex.
    // ==========================================================
    readonly property color bg:            "#0A0B0F"
    readonly property color surface:       "#14161E"
    readonly property color surfaceHi:     "#1B1E29"
    readonly property color surfaceSunk:   "#0E1016"
    readonly property color line:          "#22252F"
    readonly property color lineHi:        "#2F3341"

    readonly property color accent:        "#7C5CFF"
    readonly property color accentSoft:    "#A78BFA"
    readonly property color ambientWarm:   "#F2A73B"
    readonly property color success:       "#2DD4A7"
    readonly property color danger:        "#FF5A5F"

    readonly property color txt:           "#F4F6FA"
    readonly property color txtDim:        "#98A1B2"
    readonly property color txtFaint:      "#5C6473"

    // Mono face for the wordmark. Resolved against the installed families
    // rather than set through font.families: that property makes the engine
    // abort loading the component on Qt 6.11, and silently — no error text.
    readonly property string monoFamily: {
        var wanted = ["JetBrains Mono", "JetBrainsMono Nerd Font", "Cascadia Code",
                      "SF Mono", "Consolas", "DejaVu Sans Mono", "Liberation Mono"]
        var installed = Qt.fontFamilies()
        for (var i = 0; i < wanted.length; ++i)
            if (installed.indexOf(wanted[i]) !== -1)
                return wanted[i]
        return "monospace"
    }

    // Motion constants — one place to retune the whole app's feel.
    readonly property int   tFast:  140
    readonly property int   tBase:  200
    readonly property int   tSlow:  340

    // Icon paths used by Glyph.
    readonly property var icons: ({
        bolt:     "M13.2 2.5L4.8 13.4h6.3l-1.3 8.1 8.4-10.9h-6.3z",
        chevron:  "M5 9l7 7 7-7",
        settings: "M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z",
        github:   "M9 19c-5 1.5-5-2.5-7-3m14 6v-3.87a3.37 3.37 0 0 0-.94-2.61c3.14-.35 6.44-1.54 6.44-7A5.44 5.44 0 0 0 20 4.77 5.07 5.07 0 0 0 19.91 1S18.73.65 16 2.48a13.38 13.38 0 0 0-7 0C6.27.65 5.09 1 5.09 1A5.07 5.07 0 0 0 5 4.77a5.44 5.44 0 0 0-1.5 3.78c0 5.42 3.3 6.61 6.44 7A3.37 3.37 0 0 0 9 18.13V22"
    })

    // Last Ambient level the device confirmed. The snapshot reports 0 while
    // in Noise Cancelling or Off, and switching back must not send that.
    property int lastAmbientLevel: 10
    Connections {
        target: controller
        function onStateChanged() {
            if (controller.noiseControlMode === "ambient" && controller.ambientLevel >= 1)
                window.lastAmbientLevel = controller.ambientLevel
        }
    }

    readonly property bool live: controller.connected && !controller.busy

    function known(feature) {
        var f = controller.featureStatus[feature]
        return controller.connected && f !== undefined && f.availability === "valid"
    }

    function batteryText() {
        if (!controller.connected) return ""
        var pct = function(v) { return v >= 0 ? v + "%" : "—" }
        var text = (controller.batteryLeft >= 0 || controller.batteryRight >= 0)
            ? "L " + pct(controller.batteryLeft) + " · R " + pct(controller.batteryRight)
              + (controller.batteryCase >= 0 ? " · Case " + pct(controller.batteryCase) : "")
            : "Battery " + pct(controller.batteryLevel)
        return text + (controller.isCharging ? " · Charging" : "")
    }

    readonly property var presets: controller.tenBandEqualizer ? [
        { id: 0x00, name: "Off" },
        { id: 0xa0, name: "Custom" }
    ] : [
        { id: 0x00, name: "Off" },
        { id: 0x16, name: "Bass Boost" },
        { id: 0x15, name: "Treble Boost" },
        { id: 0x14, name: "Vocal" },
        { id: 0x10, name: "Bright" },
        { id: 0x11, name: "Excited" },
        { id: 0x12, name: "Mellow" },
        { id: 0x13, name: "Relaxed" },
        { id: 0x17, name: "Speech" },
        { id: 0xa0, name: "Custom" }
    ]

    function sendBands(changedIndex, value) {
        var count = controller.tenBandEqualizer ? 10 : 5
        var next = []
        for (var i = 0; i < count; ++i) {
            var current = controller.equalizerBands[i]
            next.push(i === changedIndex ? Math.round(value) : (current !== undefined ? current : 0))
        }
        controller.setEqualizerCustom(controller.tenBandEqualizer ? 0 : controller.clearBass, next)
    }

    // ==========================================================
    // HEADER: device picker, status, settings
    // ==========================================================
    header: Rectangle {
        implicitHeight: 76
        color: window.surface
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: window.line }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 16
            spacing: 14

            Item {
                Layout.preferredWidth: 48
                Layout.preferredHeight: 48
                Image {
                    id: deviceArt
                    anchors.fill: parent
                    source: controller.heroImagePath.length ? "../" + controller.heroImagePath : ""
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                    opacity: controller.connected ? 1.0 : 0.4
                }
                BrandTile {
                    anchors.centerIn: parent
                    width: 36
                    height: 36
                    visible: deviceArt.status !== Image.Ready
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                NeoCombo {
                    id: devicePicker
                    Layout.fillWidth: true
                    Layout.maximumWidth: 320
                    model: controller.pairedDevices
                    textRole: "name"
                    displayText: controller.deviceName.length ? controller.deviceName : "Choose a device"
                    confirmedIndex: {
                        var list = controller.pairedDevices
                        for (var i = 0; i < list.length; ++i)
                            if (list[i].address === controller.deviceAddress) return i
                        return -1
                    }
                    enabled: !controller.busy
                    popup.onAboutToShow: controller.refreshDiscoveredDevices()
                    onActivated: function(index) {
                        var d = controller.pairedDevices[index]
                        if (d && d.address !== controller.deviceAddress) controller.connectDevice(d.address, d.name)
                    }
                }

                RowLayout {
                    spacing: 6
                    Rectangle {
                        Layout.preferredWidth: 7
                        Layout.preferredHeight: 7
                        radius: 3.5
                        color: controller.connected ? window.success : window.danger
                    }
                    Text {
                        textFormat: Text.PlainText
                        text: (controller.connected ? "Connected" : "Not connected")
                              + (controller.connected ? " · " + window.batteryText() : "")
                              + " · " + controller.linkLabel
                        color: window.txtDim
                        font.pixelSize: 11
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: 36
                Layout.preferredHeight: 36
                radius: 10
                color: gearHover.hovered ? window.surfaceHi : "transparent"
                Glyph { anchors.centerIn: parent; path: window.icons.settings; size: 18; color: window.txtDim }
                HoverHandler { id: gearHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: settingsPopup.open() }
                Accessible.role: Accessible.Button
                Accessible.name: "Settings"
            }
        }
    }

    footer: Rectangle {
        color: window.surface
        height: statusText.implicitHeight + 20
        Text {
            id: statusText
            anchors.fill: parent
            anchors.margins: 10
            anchors.leftMargin: 20
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            font.pixelSize: 12
            color: controller.lastError.length ? window.danger : window.txtFaint
            text: controller.lastError.length ? controller.lastError :
                controller.busy ? "Working…" : "Connection: " + controller.connectionState
        }
    }

    // ==========================================================
    // CONTROLS: everything on one scrolling page
    // ==========================================================
    ScrollView {
        id: scroller
        anchors.fill: parent
        contentWidth: availableWidth

        ColumnLayout {
            width: scroller.availableWidth
            spacing: 14

            Item { Layout.preferredHeight: 6 }

            // Shown until a device is connected; every control below needs one.
            Section {
                Layout.leftMargin: 20; Layout.rightMargin: 20
                visible: !controller.connected
                title: "No device"
                Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    wrapMode: Text.WordWrap
                    text: "Pick paired headphones from the list at the top. The controls appear once they connect."
                    color: window.txtDim
                    font.pixelSize: 13
                }
            }

            // ---------------- Noise control ----------------
            Section {
                Layout.leftMargin: 20; Layout.rightMargin: 20
                title: "Noise control"
                visible: controller.connected && (controller.hasAnc || controller.hasAmbient)
                enabled: window.live

                // One segmented row instead of three cards.
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 11
                    color: window.surfaceSunk
                    border.width: 1
                    border.color: window.line

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 3
                        spacing: 3
                        Repeater {
                            model: [
                                { mode: "cancelling", label: "Noise Cancelling", show: controller.hasAnc },
                                { mode: "ambient",    label: "Ambient",          show: controller.hasAmbient },
                                { mode: "off",        label: "Off",              show: true }
                            ]
                            delegate: Rectangle {
                                id: segment
                                required property var modelData
                                readonly property bool current: controller.noiseControlMode === modelData.mode
                                visible: modelData.show
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 8
                                color: current ? window.accent : segHover.hovered ? window.surfaceHi : "transparent"
                                Behavior on color { ColorAnimation { duration: window.tFast } }
                                Text {
                                    anchors.centerIn: parent
                                    textFormat: Text.PlainText
                                    text: segment.modelData.label
                                    color: segment.current ? "white" : window.txtDim
                                    font.pixelSize: 13
                                    font.weight: segment.current ? Font.DemiBold : Font.Normal
                                }
                                HoverHandler { id: segHover; cursorShape: Qt.PointingHandCursor }
                                TapHandler {
                                    onTapped: {
                                        if (segment.current) return
                                        if (segment.modelData.mode === "cancelling") controller.setAnc(true)
                                        else if (segment.modelData.mode === "ambient") controller.setAmbient(window.lastAmbientLevel, controller.focusOnVoice)
                                        else controller.setNoiseControlOff()
                                    }
                                }
                                Accessible.role: Accessible.RadioButton
                                Accessible.name: segment.modelData.label
                                Accessible.checked: segment.current
                            }
                        }
                    }
                }

                SettingRow {
                    visible: controller.noiseControlMode === "ambient"
                    label: "Ambient level"
                    RowLayout {
                        spacing: 10
                        NeoSlider {
                            id: ambientSlider
                            Layout.preferredWidth: 220
                            from: 1; to: 20; stepSize: 1
                            confirmedValue: Math.max(1, controller.ambientLevel)
                            // Send once on release (or on each keyboard step), not on every drag tick.
                            onPressedChanged: if (!pressed) controller.setAmbient(Math.round(value), controller.focusOnVoice)
                            onMoved: if (!pressed) controller.setAmbient(Math.round(value), controller.focusOnVoice)
                        }
                        Text {
                            Layout.preferredWidth: 22
                            textFormat: Text.PlainText
                            text: Math.round(ambientSlider.value)
                            color: window.txt
                            font.pixelSize: 13
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }

                SettingRow {
                    visible: controller.noiseControlMode === "ambient" && controller.hasFocusOnVoice
                    label: "Focus on Voice"
                    detail: "Let speech through, reduce background noise"
                    NeoSwitch {
                        confirmedChecked: controller.focusOnVoice
                        onToggled: controller.setAmbient(window.lastAmbientLevel, checked)
                    }
                }
            }

            // ---------------- Equalizer ----------------
            Section {
                Layout.leftMargin: 20; Layout.rightMargin: 20
                title: controller.tenBandEqualizer ? "Equalizer · 10 bands" : "Equalizer"
                visible: controller.connected && controller.hasEqualizer
                enabled: window.live

                SettingRow {
                    label: "Preset"
                    NeoCombo {
                        model: window.presets
                        textRole: "name"
                        displayText: window.known("equalizer") ? controller.equalizerPresetName : "Unknown"
                        confirmedIndex: {
                            for (var i = 0; i < window.presets.length; ++i)
                                if (window.presets[i].id === controller.equalizerPreset) return i
                            return -1
                        }
                        onActivated: function(index) { controller.setEqualizerPreset(window.presets[index].id) }
                    }
                }

                SettingRow {
                    visible: controller.autoEqAvailable
                    label: "Adapt to what's playing"
                    detail: "Nudges the bands to suit this computer's audio. Changing the EQ turns it off."
                    NeoSwitch { confirmedChecked: controller.autoEq; onToggled: controller.setAutoEq(checked) }
                }

                Item {
                    id: bandArea
                    Layout.fillWidth: true
                    Layout.preferredHeight: 190
                    readonly property int bandCount: controller.tenBandEqualizer ? 10 : 5

                    RowLayout {
                        anchors.fill: parent
                        spacing: 4
                        Repeater {
                            // 10-band centres follow Sound Connect's XM6 manual EQ.
                            model: controller.tenBandEqualizer
                                   ? ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
                                   : ["400", "1k", "2.5k", "6.3k", "16k"]
                            delegate: BandSlider {
                                id: band
                                required property int index
                                required property var modelData
                                // BandSlider ignores fillWidth, so give each an equal share explicitly.
                                Layout.preferredWidth: Math.max(implicitWidth,
                                    (bandArea.width - (bandArea.bandCount - 1) * 4) / bandArea.bandCount)
                                Layout.fillHeight: true
                                from: controller.tenBandEqualizer ? 0 : -10
                                to: controller.tenBandEqualizer ? 12 : 10
                                stepSize: 1
                                signedValues: !controller.tenBandEqualizer
                                label: modelData
                                value: controller.equalizerBands[index] !== undefined ? controller.equalizerBands[index] : 0
                                onMoved: function(v) { window.sendBands(band.index, v) }
                            }
                        }
                    }
                }

                SettingRow {
                    visible: controller.hasClearBass
                    label: "Clear Bass"
                    RowLayout {
                        spacing: 10
                        NeoSlider {
                            id: bassSlider
                            Layout.preferredWidth: 220
                            from: -10; to: 10; stepSize: 1
                            confirmedValue: controller.clearBass
                            onPressedChanged: if (!pressed) controller.setEqualizerCustom(Math.round(value), controller.equalizerBands)
                            onMoved: if (!pressed) controller.setEqualizerCustom(Math.round(value), controller.equalizerBands)
                        }
                        Text {
                            Layout.preferredWidth: 22
                            textFormat: Text.PlainText
                            text: (bassSlider.value > 0 ? "+" : "") + Math.round(bassSlider.value)
                            color: window.txt
                            font.pixelSize: 13
                            horizontalAlignment: Text.AlignRight
                        }
                    }
                }
            }

            // ---------------- Other features ----------------
            Section {
                Layout.leftMargin: 20; Layout.rightMargin: 20
                title: "Features"
                visible: controller.connected && (controller.hasDsee || controller.hasSpeakToChat
                         || controller.hasAdaptiveVolume || controller.hasAutoPowerOff)
                enabled: window.live

                SettingRow {
                    visible: controller.hasDsee
                    label: "DSEE"
                    detail: window.known("dsee") ? "Upscales compressed audio" : "State unknown"
                    NeoSwitch { confirmedChecked: controller.dsee; onToggled: controller.setDsee(checked) }
                }
                SettingRow {
                    visible: controller.hasSpeakToChat
                    label: "Speak-to-Chat"
                    detail: window.known("speakToChat") ? "Pause and let sound in when you talk" : "State unknown"
                    NeoSwitch { confirmedChecked: controller.speakToChat; onToggled: controller.setSpeakToChat(checked) }
                }
                SettingRow {
                    visible: controller.hasAdaptiveVolume
                    label: "Adaptive Volume"
                    detail: window.known("adaptiveVolume") ? "Adjust volume to your surroundings" : "State unknown"
                    NeoSwitch { confirmedChecked: controller.adaptiveVolume; onToggled: controller.setAdaptiveVolume(checked) }
                }
                SettingRow {
                    visible: controller.hasAutoPowerOff
                    label: "Auto Power-Off"
                    NeoCombo {
                        model: ["Off", "5 minutes", "15 minutes", "30 minutes", "1 hour", "3 hours"]
                        confirmedIndex: window.known("autoPowerOff") ? controller.autoPowerOff : -1
                        displayText: currentIndex >= 0 ? currentText : "Unknown"
                        onActivated: function(index) { controller.setAutoPowerOff(index) }
                    }
                }
            }

            Item { Layout.preferredHeight: 6 }
        }
    }

    // ==========================================================
    // SETTINGS
    // ==========================================================
    Popup {
        id: settingsPopup
        objectName: "settingsPopup"
        anchors.centerIn: Overlay.overlay
        width: Math.min(420, window.width - 40)
        modal: true
        padding: 22
        background: Rectangle {
            radius: 16
            color: window.surface
            border.width: 1
            border.color: window.lineHi
        }
        Overlay.modal: Rectangle { color: Qt.rgba(0, 0, 0, 0.55) }

        contentItem: ColumnLayout {
            spacing: 16
            Eyebrow { text: "Settings" }
            SettingRow {
                label: "Launch at login"
                NeoSwitch {
                    id: autostartSwitch
                    confirmedChecked: controller.autostart
                    onToggled: controller.setAutostart(checked)
                    Connections {
                        target: controller
                        function onAutostartChanged() { autostartSwitch.checked = Qt.binding(function() { return controller.autostart }) }
                    }
                }
            }
            SettingRow {
                label: "Sony Device Center " + controller.appVersion
                detail: controller.linkLabel
                Rectangle {
                    implicitWidth: 36
                    implicitHeight: 36
                    radius: 10
                    color: ghHover.hovered ? window.surfaceHi : window.surfaceSunk
                    border.width: 1
                    border.color: window.line
                    Glyph { anchors.centerIn: parent; path: window.icons.github; size: 17; color: window.txtDim }
                    HoverHandler { id: ghHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: controller.openUrl("https://github.com/marconvcm/sony-device-center") }
                    Accessible.role: Accessible.Button
                    Accessible.name: "Open the project on GitHub"
                }
            }
            Text {
                Layout.fillWidth: true
                textFormat: Text.PlainText
                wrapMode: Text.WordWrap
                text: "Independent open-source project, not affiliated with, endorsed by, or connected to Sony Corporation. Sony and all product names are trademarks of their respective owners."
                color: window.txtFaint
                font.pixelSize: 11
            }
        }
    }
}
