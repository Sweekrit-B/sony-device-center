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

        // Header
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            ColumnLayout {
                spacing: 5
                Eyebrow { text: controller.connected ? "Connected Device" : "Offline" }
                Text {
                    textFormat: Text.PlainText
                    text: controller.deviceName
                    color: window.txt
                    font.pixelSize: 30
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.7
                }
                Text {
                    textFormat: Text.PlainText
                    visible: controller.batteryLeft >= 0 || controller.batteryRight >= 0 || controller.batteryCase >= 0
                    text: "L " + (controller.batteryLeft >= 0 ? controller.batteryLeft + "%" : "—")
                        + " · R " + (controller.batteryRight >= 0 ? controller.batteryRight + "%" : "—")
                        + " · Case " + (controller.batteryCase >= 0 ? controller.batteryCase + "%" : "—")
                    color: window.txtDim
                    font.pixelSize: 12
                }
            }

            Item { Layout.fillWidth: true }

            // Compact status chips
            Repeater {
                model: [
                    { k: "Codec", v: controller.codec },
                    { k: "Battery", v: controller.batteryLevel >= 0 ? controller.batteryLevel + "%" : "Unknown" },
                    { k: "Mode", v: controller.noiseControlMode === "unknown" ? "Unknown" : controller.noiseControlMode === "cancelling" ? "ANC"
                                  : controller.noiseControlMode === "ambient" ? "Ambient" : "Off" }
                ]

                delegate: Rectangle {
                    id: statChip
                    required property var modelData
                    implicitWidth: chipCol.implicitWidth + 30
                    implicitHeight: 54
                    radius: 14
                    color: window.surface
                    border.width: 1
                    border.color: window.line

                    ColumnLayout {
                        id: chipCol
                        anchors.centerIn: parent
                        spacing: 3
                        Eyebrow {
                            Layout.alignment: Qt.AlignHCenter
                            text: statChip.modelData.k
                        }
                        Text {
                            textFormat: Text.PlainText
                            Layout.alignment: Qt.AlignHCenter
                            text: statChip.modelData.v
                            color: window.txt
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }

        // Hero
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: 24
            clip: true

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 4

                // The aura belongs to the product, not the card.
                // Centering it here keeps the rings off the labels.
                Item {
                    id: heroStage
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: 290
                    Layout.preferredHeight: 290

                    Bloom {
                        anchors.centerIn: parent
                        z: -1
                        width: 470; height: 470
                        tint: controller.noiseControlMode === "unknown" ? window.txtDim : controller.noiseControlMode === "cancelling" ? window.accent
                            : controller.noiseControlMode === "ambient" ? window.ambientWarm
                            : window.txtFaint
                        strength: controller.noiseControlMode === "off" ? 0.05 : 0.18
                        Behavior on strength { NumberAnimation { duration: window.tSlow } }
                    }

                    // Concentric rings. ANC pulls inward, Ambient opens outward.
                    Repeater {
                        model: 3
                        delegate: Rectangle {
                            id: auraRing
                            required property int index
                            readonly property bool inward: controller.noiseControlMode === "cancelling"
                            readonly property bool live: controller.noiseControlMode !== "off"

                            anchors.centerIn: parent
                            z: -1
                            width: 252 + index * 58
                            height: width
                            radius: width / 2
                            color: "transparent"
                            border.width: 1
                            border.color: inward ? window.accent : window.ambientWarm
                            opacity: 0
                            visible: live

                            SequentialAnimation {
                                running: auraRing.live
                                loops: Animation.Infinite
                                PauseAnimation { duration: auraRing.index * 700 }
                                ParallelAnimation {
                                    NumberAnimation {
                                        target: auraRing; property: "opacity"
                                        from: 0.0; to: 0.28
                                        duration: 900; easing.type: Easing.OutQuad
                                    }
                                    NumberAnimation {
                                        target: auraRing; property: "scale"
                                        from: auraRing.inward ? 1.12 : 0.90
                                        to: 1.0
                                        duration: 900; easing.type: Easing.OutQuad
                                    }
                                }
                                ParallelAnimation {
                                    NumberAnimation {
                                        target: auraRing; property: "opacity"
                                        to: 0.0
                                        duration: 1200; easing.type: Easing.InQuad
                                    }
                                    NumberAnimation {
                                        target: auraRing; property: "scale"
                                        to: auraRing.inward ? 0.88 : 1.14
                                        duration: 1200; easing.type: Easing.InQuad
                                    }
                                }
                                PauseAnimation { duration: 400 }
                            }
                        }
                    }

                    Image {
                        anchors.fill: parent
                        fillMode: Image.PreserveAspectFit
                        source: "../" + controller.heroImagePath
                        opacity: controller.connected ? 1.0 : 0.35
                        scale: heroHover.hovered ? 1.06 : 1.0

                        Behavior on scale { NumberAnimation { duration: 320; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: window.tSlow } }

                        HoverHandler { id: heroHover }
                    }
                }

                Text {
                    textFormat: Text.PlainText
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 10
                    text: controller.noiseControlMode === "unknown" ? "Unknown" : controller.noiseControlMode === "cancelling" ? "Noise Cancelling"
                        : controller.noiseControlMode === "ambient" ? "Ambient Sound"
                        : "Processing Off"
                    color: window.txt
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.2
                }

                Text {
                    textFormat: Text.PlainText
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 2
                    text: controller.noiseControlMode === "unknown" ? "Unknown" : controller.noiseControlMode === "cancelling" ? "The outside world is sealed out"
                        : controller.noiseControlMode === "ambient" ? "Level " + controller.ambientLevel + " · hearing your surroundings"
                        : "Straight signal, no processing"
                    color: window.txtFaint
                    font.pixelSize: 12
                }

                // Quick actions
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 30
                    spacing: 11

                    PillButton {
                        text: "Noise Cancelling"
                        glyphPath: window.icons.shield
                        tint: window.accent
                        active: controller.noiseControlMode === "cancelling"
                        onClicked: controller.setAnc(!active)
                    }

                    PillButton {
                        text: "Ambient"
                        glyphPath: window.icons.mic
                        tint: window.ambientWarm
                        active: controller.noiseControlMode === "ambient"
                        onClicked: controller.setAmbient(controller.ambientLevel, controller.focusOnVoice)
                    }

                    PillButton {
                        text: "Off"
                        glyphPath: window.icons.power
                        tint: window.txtDim
                        active: controller.noiseControlMode === "off"
                        onClicked: controller.setNoiseControlOff()
                    }
                }

                // Secondary: a link to another screen, not a fourth mode.
                PillButton {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 12
                    compact: true
                    text: "EQ · " + controller.equalizerPresetName
                    glyphPath: window.icons.sliders
                    onClicked: window.navIndex = 2
                }
            }
        }
    }
}
