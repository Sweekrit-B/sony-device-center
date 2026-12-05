import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes

// Tokens (colors, motion, icons) live on the window in Main.qml and are
// reached through the "window" id of the enclosing component scope.
ViewPage {
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 36
        spacing: 22

        ColumnLayout {
            spacing: 5
            Eyebrow { text: "Behaviour" }
            Text {
                textFormat: Text.PlainText
                text: "Sound & Device Features"
                color: window.txt
                font.pixelSize: 28
                font.weight: Font.DemiBold
                font.letterSpacing: -0.6
            }
            Text {
                textFormat: Text.PlainText
                text: "Upscaling, speak-to-chat, and power discipline."
                color: window.txtDim
                font.pixelSize: 13
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: 14
            columnSpacing: 14

            Repeater {
                model: [
                    { key: "dsee",     title: "DSEE Extreme",    desc: "AI restores the highs that compression threw away", glyph: window.icons.sparkle },
                    { key: "speak",    title: "Speak-to-Chat",   desc: "Pauses playback and opens ambient when you talk",   glyph: window.icons.mic },
                    { key: "adaptive", title: "Adaptive Volume", desc: "Balances level against your surroundings",          glyph: window.icons.sliders }
                ]

                delegate: Card {
                    id: featCard
                    required property var modelData
                    readonly property string featureKey: modelData.key === "speak" ? "speakToChat" : modelData.key === "adaptive" ? "adaptiveVolume" : "dsee"
                    readonly property var availability: controller.featureStatus[featureKey]
                    readonly property bool known: controller.connected && availability && availability.availability === "valid"
                    readonly property bool supported: modelData.key === "dsee" ? controller.hasDsee : modelData.key === "speak" ? controller.hasSpeakToChat : controller.hasAdaptiveVolume
                    enabled: supported && controller.connected
                    readonly property bool on: modelData.key === "dsee" ? controller.dsee
                                             : modelData.key === "speak" ? controller.speakToChat
                                             : controller.adaptiveVolume

                    Layout.fillWidth: true
                    Layout.preferredHeight: 112
                    hovered: featHover.hovered
                    active: on
                    HoverHandler { id: featHover }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 20
                        anchors.rightMargin: 20
                        spacing: 15

                        Rectangle {
                            Layout.preferredWidth: 44
                            Layout.preferredHeight: 44
                            radius: 14
                            color: featCard.on ? Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.18) : window.surfaceSunk
                            border.width: 1
                            border.color: featCard.on ? Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.5) : window.line
                            Behavior on color { ColorAnimation { duration: window.tBase } }
                            Behavior on border.color { ColorAnimation { duration: window.tBase } }

                            Glyph {
                                anchors.centerIn: parent
                                path: featCard.modelData.glyph
                                size: 21
                                color: featCard.on ? window.accentSoft : window.txtFaint
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3
                            Text {
                                textFormat: Text.PlainText
                                text: featCard.modelData.title
                                color: window.txt
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                            Text {
                                textFormat: Text.PlainText
                                Layout.fillWidth: true
                                text: !featCard.supported ? "Not supported" : !featCard.known ? "State unknown — waiting for device" : featCard.modelData.desc
                                color: window.txtFaint
                                font.pixelSize: 11
                                wrapMode: Text.WordWrap
                            }
                        }

                        NeoSwitch {
                            confirmedChecked: featCard.on
                            onToggled: {
                                if (featCard.modelData.key === "dsee") controller.setDsee(checked)
                                else if (featCard.modelData.key === "speak") controller.setSpeakToChat(checked)
                                else controller.setAdaptiveVolume(checked)
                            }
                        }
                    }
                }
            }

            // Auto power-off — a choice, not a toggle
            Card {
                Layout.fillWidth: true
                Layout.preferredHeight: 112
                hovered: powerHover.hovered
                HoverHandler { id: powerHover }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    spacing: 15

                    Rectangle {
                        Layout.preferredWidth: 44
                        Layout.preferredHeight: 44
                        radius: 14
                        color: window.surfaceSunk
                        border.width: 1
                        border.color: window.line
                        Glyph {
                            anchors.centerIn: parent
                            path: window.icons.power
                            size: 21
                            color: window.txtFaint
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text {
                            textFormat: Text.PlainText
                            text: "Auto Power-Off"
                            color: window.txt
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }
                        Text {
                            textFormat: Text.PlainText
                            Layout.fillWidth: true
                            text: "Shut down after idle or removal"
                            color: window.txtFaint
                            font.pixelSize: 11
                            wrapMode: Text.WordWrap
                        }
                    }

                    ComboBox {
                        id: powerCombo
                        implicitWidth: 134
                        implicitHeight: 38
                        model: ["Off", "5 Minutes", "15 Minutes", "30 Minutes", "1 Hour", "3 Hours"]
                        currentIndex: controller.featureStatus.autoPowerOff && controller.featureStatus.autoPowerOff.availability === "valid" ? controller.autoPowerOff : -1
                        Connections {
                            target: controller
                            function onStateChanged() { powerCombo.currentIndex = Qt.binding(function() {
                                return controller.featureStatus.autoPowerOff && controller.featureStatus.autoPowerOff.availability === "valid" ? controller.autoPowerOff : -1
                            }) }
                        }
                        onActivated: controller.setAutoPowerOff(index)

                        background: Rectangle {
                            radius: 11
                            color: powerCombo.hovered ? window.surfaceHi : window.surfaceSunk
                            border.width: 1
                            border.color: powerCombo.hovered ? window.lineHi : window.line
                            Behavior on color { ColorAnimation { duration: window.tFast } }
                        }

                        contentItem: Text {
                            textFormat: Text.PlainText
                            leftPadding: 13
                            rightPadding: 28
                            text: powerCombo.displayText
                            color: window.txt
                            font.pixelSize: 12
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }

                        indicator: Glyph {
                            x: powerCombo.width - width - 12
                            y: powerCombo.height / 2 - height / 2
                            size: 14
                            color: window.txtFaint
                            path: window.icons.chevron
                            rotation: powerCombo.popup.visible ? 180 : 0
                            Behavior on rotation { NumberAnimation { duration: window.tBase } }
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
