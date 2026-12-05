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
        spacing: 20

        ColumnLayout {
            spacing: 5
            Eyebrow { text: "Signature" }
            Text {
                textFormat: Text.PlainText
                text: "Equalizer"
                color: window.txt
                font.pixelSize: 28
                font.weight: Font.DemiBold
                font.letterSpacing: -0.6
            }
            Text {
                textFormat: Text.PlainText
                text: controller.tenBandEqualizer ? "Ten bands, fine-grained."
                      : "Five bands, plus dedicated Clear Bass."
                color: window.txtDim
                font.pixelSize: 13
            }
        }

        // Presets — wrapping flow, not ten crushed columns
        Flow {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: controller.tenBandEqualizer ? [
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

                delegate: Rectangle {
                    id: chip
                    required property var modelData
                    readonly property bool current: controller.equalizerPreset === modelData.id

                    width: chipText.implicitWidth + 30
                    height: 38
                    radius: 19
                    color: current ? Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.18)
                         : chipHover.hovered ? window.surfaceHi : window.surface
                    border.width: 1
                    border.color: current ? Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.7)
                                : chipHover.hovered ? window.lineHi : window.line

                    Behavior on color { ColorAnimation { duration: window.tFast } }
                    Behavior on border.color { ColorAnimation { duration: window.tFast } }

                    scale: chipTap.pressed ? 0.94 : (chipHover.hovered ? 1.04 : 1.0)
                    Behavior on scale {
                        NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 2.4 }
                    }

                    HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { id: chipTap; onTapped: controller.setEqualizerPreset(chip.modelData.id) }

                    Text {
                        textFormat: Text.PlainText
                        id: chipText
                        anchors.centerIn: parent
                        text: chip.modelData.name
                        color: chip.current ? window.txt : window.txtDim
                        font.pixelSize: 12
                        font.weight: chip.current ? Font.DemiBold : Font.Normal
                        Behavior on color { ColorAnimation { duration: window.tFast } }
                    }
                }
            }
        }

        // Equalizer bands
        Card {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    Eyebrow { text: controller.tenBandEqualizer ? "10-Band" : "5-Band · ±10 dB" }
                    Item { Layout.fillWidth: true }
                    Text {
                        textFormat: Text.PlainText
                        text: controller.equalizerPresetName
                        color: window.accentSoft
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }

                RowLayout {
                    id: eqBandRow
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 4
                    readonly property int bandCount: controller.tenBandEqualizer ? 10 : 5

                    Repeater {
                        // 10-band center frequencies read off Sony Sound Connect's
                        // manual EQ for the WH-1000XM6 (standard ISO octave centers).
                        model: controller.tenBandEqualizer
                               ? ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
                               : ["400", "1k", "2.5k", "6.3k", "16k"]

                        delegate: BandSlider {
                            id: bandItem
                            required property int index
                            required property var modelData

                            // Pin each band to an equal 1/N share of the width the
                            // row actually has to fill. This must be derived from the
                            // row's PARENT width (externally fixed by the card), not
                            // from eqBandRow.width: the row width is itself the sum of
                            // these delegates, so binding to it feeds back on itself
                            // and collapses every band to its 34px implicit width,
                            // leaving them clustered at the left. A bare
                            // Layout.fillWidth is not honored for this custom
                            // ColumnLayout delegate, which is why the share is set
                            // explicitly.
                            Layout.preferredWidth: (eqBandRow.parent && eqBandRow.parent.width > 0)
                                ? Math.max(implicitWidth,
                                    (eqBandRow.parent.width - (eqBandRow.bandCount - 1) * eqBandRow.spacing) / eqBandRow.bandCount)
                                : implicitWidth
                            Layout.fillHeight: true

                            from: controller.tenBandEqualizer ? 0 : -10
                            to: controller.tenBandEqualizer ? 12 : 10
                            stepSize: 1
                            signedValues: !controller.tenBandEqualizer
                            label: modelData
                            value: (controller.equalizerBands && controller.equalizerBands[index] !== undefined)
                                   ? controller.equalizerBands[index] : 0

                            onMoved: function(v) {
                                var next = []
                                for (var i = 0; i < (controller.tenBandEqualizer ? 10 : 5); ++i) {
                                    next.push(i === bandItem.index
                                        ? Math.round(v)
                                        : ((controller.equalizerBands && controller.equalizerBands[i] !== undefined)
                                            ? controller.equalizerBands[i] : 0))
                                }
                                controller.setEqualizerCustom(controller.tenBandEqualizer ? 0 : controller.clearBass, next)
                            }
                        }
                    }
                }
            }
        }

        // Clear Bass
        Card {
            visible: controller.hasClearBass
            Layout.fillWidth: true
            Layout.preferredHeight: 96

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                spacing: 22

                ColumnLayout {
                    Layout.preferredWidth: 210
                    spacing: 2
                    Text {
                        textFormat: Text.PlainText
                        text: "Clear Bass"
                        color: window.txt
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                    Text {
                        textFormat: Text.PlainText
                        text: "Sub-bass weight, no distortion"
                        color: window.txtFaint
                        font.pixelSize: 11
                    }
                }

                NeoSlider {
                    Layout.fillWidth: true
                    from: -10; to: 10; stepSize: 1
                    confirmedValue: controller.clearBass
                    onMoved: controller.setEqualizerCustom(Math.round(value), controller.equalizerBands)
                }

                Rectangle {
                    implicitWidth: 56
                    implicitHeight: 34
                    radius: 11
                    color: Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.16)
                    border.width: 1
                    border.color: Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.5)
                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent
                        text: (controller.clearBass > 0 ? "+" : "") + controller.clearBass
                        color: window.accentSoft
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                }
            }
        }
    }
}
