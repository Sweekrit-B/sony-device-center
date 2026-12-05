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
        spacing: 24

        ColumnLayout {
            spacing: 5
            Eyebrow { text: "Isolation" }
            Text {
                textFormat: Text.PlainText
                text: "Noise Control"
                color: window.txt
                font.pixelSize: 28
                font.weight: Font.DemiBold
                font.letterSpacing: -0.6
            }
            Text {
                textFormat: Text.PlainText
                text: "Choose how much of the world gets through."
                color: window.txtDim
                font.pixelSize: 13
            }
        }

        // Mode cards — big targets, honest states
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 132
            spacing: 14

            Repeater {
                model: [
                    { mode: "cancelling", label: "Noise Cancelling", glyph: window.icons.shield, desc: "Seal out the room", tint: window.accent },
                    { mode: "ambient",    label: "Ambient Sound",    glyph: window.icons.mic,    desc: "Let the room in",   tint: window.ambientWarm },
                    { mode: "off",        label: "Off",              glyph: window.icons.power,  desc: "No processing",     tint: window.txtDim }
                ]

                delegate: Card {
                    id: modeCard
                    required property var modelData
                    readonly property bool current: controller.noiseControlMode === modelData.mode

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    active: current
                    hovered: modeHover.hovered
                    scale: modeTap.pressed ? 0.975 : (modeHover.hovered ? 1.012 : 1.0)

                    Behavior on scale {
                        NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.8 }
                    }

                    HoverHandler { id: modeHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        id: modeTap
                        onTapped: {
                            if (modeCard.modelData.mode === "cancelling") controller.setAnc(true)
                            else if (modeCard.modelData.mode === "ambient") controller.setAmbient(controller.ambientLevel, controller.focusOnVoice)
                            else controller.setNoiseControlOff()
                        }
                    }

                    ColumnLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: 20
                        anchors.rightMargin: 20
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 42
                                Layout.preferredHeight: 42
                                radius: 13
                                color: modeCard.current
                                     ? Qt.rgba(modeCard.modelData.tint.r, modeCard.modelData.tint.g, modeCard.modelData.tint.b, 0.18)
                                     : window.surfaceSunk
                                border.width: 1
                                border.color: modeCard.current
                                     ? Qt.rgba(modeCard.modelData.tint.r, modeCard.modelData.tint.g, modeCard.modelData.tint.b, 0.5)
                                     : window.line
                                Behavior on color { ColorAnimation { duration: window.tBase } }
                                Behavior on border.color { ColorAnimation { duration: window.tBase } }

                                Glyph {
                                    anchors.centerIn: parent
                                    path: modeCard.modelData.glyph
                                    size: 21
                                    color: modeCard.current ? modeCard.modelData.tint : window.txtFaint
                                }
                            }

                            Item { Layout.fillWidth: true }

                            // Active dot, animated in
                            Rectangle {
                                Layout.preferredWidth: 9
                                Layout.preferredHeight: 9
                                radius: 4.5
                                color: modeCard.modelData.tint
                                opacity: modeCard.current ? 1 : 0
                                scale: modeCard.current ? 1 : 0.4
                                Behavior on opacity { NumberAnimation { duration: window.tBase } }
                                Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 3 } }
                            }
                        }

                        ColumnLayout {
                            spacing: 2
                            Text {
                                textFormat: Text.PlainText
                                text: modeCard.modelData.label
                                color: window.txt
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                            Text {
                                textFormat: Text.PlainText
                                text: modeCard.modelData.desc
                                color: window.txtFaint
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }
        }

        // Ambient detail
        Card {
            id: ambientCard
            Layout.fillWidth: true
            Layout.preferredHeight: 178
            readonly property bool live: controller.noiseControlMode === "ambient"
            opacity: live ? 1.0 : 0.42
            enabled: live
            Behavior on opacity { NumberAnimation { duration: window.tSlow; easing.type: Easing.OutQuad } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 18

                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        spacing: 2
                        Eyebrow { text: "Ambient" }
                        Text {
                            textFormat: Text.PlainText
                            text: "Sound Level"
                            color: window.txt
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        implicitWidth: 56
                        implicitHeight: 34
                        radius: 11
                        color: Qt.rgba(window.ambientWarm.r, window.ambientWarm.g, window.ambientWarm.b, 0.16)
                        border.width: 1
                        border.color: Qt.rgba(window.ambientWarm.r, window.ambientWarm.g, window.ambientWarm.b, 0.5)
                        Text {
                            textFormat: Text.PlainText
                            anchors.centerIn: parent
                            text: Math.round(ambientSlider.value)
                            color: window.ambientWarm
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }
                    }
                }

                NeoSlider {
                    id: ambientSlider
                    Layout.fillWidth: true
                    from: 1; to: 20; stepSize: 1
                    confirmedValue: controller.ambientLevel
                    onMoved: controller.setAmbient(Math.round(value), voiceSwitch.checked)
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            textFormat: Text.PlainText
                            text: "Focus on Voice"
                            color: window.txt
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }
                        Text {
                            textFormat: Text.PlainText
                            text: "Lift human speech, filter the low rumble"
                            color: window.txtFaint
                            font.pixelSize: 11
                        }
                    }
                    NeoSwitch {
                        id: voiceSwitch
                        confirmedChecked: controller.focusOnVoice
                        onToggled: controller.setAmbient(controller.ambientLevel, checked)
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
