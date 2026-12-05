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
            Eyebrow { text: "Easy Switch" }
            Text {
                textFormat: Text.PlainText
                text: "Paired Devices"
                color: window.txt
                font.pixelSize: 28
                font.weight: Font.DemiBold
                font.letterSpacing: -0.6
            }
            Text {
                textFormat: Text.PlainText
                text: "Hand the connection to another set without re-pairing."
                color: window.txtDim
                font.pixelSize: 13
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 11

            Repeater {
                model: controller.pairedDevices

                delegate: Card {
                    id: devCard
                    required property var modelData
                    readonly property bool current: modelData.name === controller.deviceName

                    Layout.fillWidth: true
                    Layout.preferredHeight: 84
                    active: current
                    hovered: devHover.hovered
                    scale: (devHover.hovered && !current) ? 1.006 : 1.0
                    Behavior on scale { NumberAnimation { duration: window.tBase } }

                    HoverHandler { id: devHover }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 20
                        anchors.rightMargin: 20
                        spacing: 16

                        Rectangle {
                            Layout.preferredWidth: 48
                            Layout.preferredHeight: 48
                            radius: 15
                            color: devCard.current ? Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.18) : window.surfaceSunk
                            border.width: 1
                            border.color: devCard.current ? Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.5) : window.line

                            Glyph {
                                anchors.centerIn: parent
                                path: window.icons.headphones
                                size: 22
                                color: devCard.current ? window.accentSoft : window.txtFaint
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 3
                            Text {
                                textFormat: Text.PlainText
                                text: devCard.modelData.name
                                color: window.txt
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                            RowLayout {
                                spacing: 7
                                Rectangle {
                                    Layout.preferredWidth: 6
                                    Layout.preferredHeight: 6
                                    radius: 3
                                    color: devCard.current ? window.success : window.txtFaint
                                }
                                Text {
                                    textFormat: Text.PlainText
                                    text: devCard.current ? "Connected" : "Available"
                                    color: devCard.current ? window.success : window.txtFaint
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                }
                                Text {
                                    textFormat: Text.PlainText
                                    text: "·  " + devCard.modelData.address
                                    color: window.txtFaint
                                    font.pixelSize: 11
                                }
                            }
                        }

                        PillButton {
                            // Fixed width so the action column lines
                            // up down the list regardless of label.
                            Layout.preferredWidth: 132
                            Layout.alignment: Qt.AlignVCenter
                            implicitHeight: 40
                            text: devCard.current ? "Active" : "Connect"
                            glyphPath: devCard.current ? "" : window.icons.swap
                            active: devCard.current
                            enabled: !devCard.current
                            opacity: enabled ? 1.0 : 0.8
                            onClicked: controller.connectDevice(devCard.modelData.address, devCard.modelData.name)
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }
    }
}
