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
            Eyebrow { text: "Preferences & Details" }
            Text {
                textFormat: Text.PlainText
                text: "Settings"
                color: window.txt
                font.pixelSize: 28
                font.weight: Font.DemiBold
                font.letterSpacing: -0.6
            }
            Text {
                textFormat: Text.PlainText
                text: "System startup, application version, and community links."
                color: window.txtDim
                font.pixelSize: 13
            }
        }

        // Card 1: System preferences
        Card {
            Layout.fillWidth: true
            Layout.preferredHeight: 88

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 22
                spacing: 16

                // Row 1: Init with OS
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16

                    Rectangle {
                        Layout.preferredWidth: 38
                        Layout.preferredHeight: 38
                        radius: 11
                        color: Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.14)
                        border.width: 1
                        border.color: Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.35)

                        Glyph {
                            anchors.centerIn: parent
                            path: window.icons.power
                            size: 18
                            color: window.accentSoft
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3
                        Text {
                            textFormat: Text.PlainText
                            text: "Launch at System Startup"
                            color: window.txt
                            font.pixelSize: 14
                            font.weight: Font.DemiBold
                        }
                        Text {
                            textFormat: Text.PlainText
                            text: "Automatically launch Sony Device Center when you log in to your desktop."
                            color: window.txtDim
                            font.pixelSize: 12
                        }
                    }

                    NeoSwitch {
                        confirmedChecked: controller.autostart
                        onToggled: controller.setAutostart(checked)
                    }
                }

            }
        }

        // Split Cards: About Application & Community/Donate
        RowLayout {
            Layout.fillWidth: true
            spacing: 18

            // Left Card: About App & Version
            Card {
                Layout.fillWidth: true
                Layout.preferredHeight: 184

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 14

                    RowLayout {
                        spacing: 14
                        BrandTile {
                            Layout.preferredWidth: 42
                            Layout.preferredHeight: 42
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                textFormat: Text.PlainText
                                text: "About Application"
                                color: window.txt
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                            Text {
                                textFormat: Text.PlainText
                                text: "Sony Device Center"
                                color: window.txtDim
                                font.pixelSize: 12
                            }
                        }

                        Rectangle {
                            Layout.preferredHeight: 28
                            Layout.preferredWidth: verLabel.implicitWidth + 20
                            radius: 14
                            color: window.surfaceSunk
                            border.width: 1
                            border.color: window.lineHi

                            Text {
                                textFormat: Text.PlainText
                                id: verLabel
                                anchors.centerIn: parent
                                text: "v" + controller.appVersion
                                color: window.accentSoft
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: window.line
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 16

                        ColumnLayout {
                            spacing: 2
                            Eyebrow { text: "Protocol Core" }
                            Text {
                                textFormat: Text.PlainText
                                text: "MDR V1 & V2 (C++20)"
                                color: window.txt
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }
                        }

                        ColumnLayout {
                            spacing: 2
                            Eyebrow { text: "Framework" }
                            Text {
                                textFormat: Text.PlainText
                                text: "Qt 6 Quick / QML"
                                color: window.txt
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }
                        }

                        ColumnLayout {
                            spacing: 2
                            Eyebrow { text: "License" }
                            Text {
                                textFormat: Text.PlainText
                                text: "MIT Open Source"
                                color: window.txt
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }
                        }
                    }
                }
            }

            // Right Card: GitHub & Donate
            Card {
                Layout.fillWidth: true
                Layout.preferredHeight: 184

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 22
                    spacing: 14

                    RowLayout {
                        spacing: 14
                        Rectangle {
                            Layout.preferredWidth: 42
                            Layout.preferredHeight: 42
                            radius: 12
                            color: Qt.rgba(window.danger.r, window.danger.g, window.danger.b, 0.16)
                            border.width: 1
                            border.color: Qt.rgba(window.danger.r, window.danger.g, window.danger.b, 0.45)

                            Glyph {
                                anchors.centerIn: parent
                                path: window.icons.heart
                                size: 20
                                color: window.danger
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                textFormat: Text.PlainText
                                text: "Community & Support"
                                color: window.txt
                                font.pixelSize: 15
                                font.weight: Font.DemiBold
                            }
                            Text {
                                textFormat: Text.PlainText
                                text: "GitHub & Sponsorship"
                                color: window.txtDim
                                font.pixelSize: 12
                            }
                        }
                    }

                    Text {
                        textFormat: Text.PlainText
                        Layout.fillWidth: true
                        text: "Enjoying Sony Device Center? Support the development or check out the open-source repository."
                        color: window.txtDim
                        font.pixelSize: 12
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        spacing: 10

                        PillButton {
                            compact: true
                            glyphPath: window.icons.github
                            text: "GitHub"
                            onClicked: controller.openUrl("https://github.com/marconvcm/sony-device-center")
                        }

                        PillButton {
                            compact: true
                            tint: window.danger
                            glyphPath: window.icons.heart
                            text: "Donate"
                            onClicked: controller.openUrl("https://github.com/sponsors/marconvcm")
                        }
                    }
                }
            }
        }

        // Independent-project notice. It lives on the page rather
        // than inside the About card because it is a trademark
        // statement, not a detail about the build.
        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 10
            Layout.preferredHeight: 1
            color: window.line
        }

        Text {
            textFormat: Text.PlainText
            Layout.fillWidth: true
            text: "Sony Device Center is an independent open-source project, free for anyone to use, study and modify. It is not affiliated with, endorsed by, or connected to Sony Corporation. Sony and all product names are trademarks of their respective owners."
            color: window.txtFaint
            font.pixelSize: 12
            lineHeight: 1.4
            wrapMode: Text.WordWrap
        }

        Item { Layout.fillHeight: true }
    }
}
