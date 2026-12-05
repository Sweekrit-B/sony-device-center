import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes

// Tokens (colors, motion, icons) live on the window in Main.qml and are
// reached through the "window" id of the enclosing component scope.
// Vertical EQ band. Fills outward from the zero line, because that's what it means.
ColumnLayout {
    id: band
    property string label: ""
    property real value: 0
    property real from: -10
    property real to: 10
    property real stepSize: 1
    property bool signedValues: true
    readonly property real zeroPosition: (0 - from) / (to - from)
    signal moved(real v)

    spacing: 10

    Text {
        textFormat: Text.PlainText
        Layout.alignment: Qt.AlignHCenter
        text: (band.signedValues && band.value > 0 ? "+" : "") + Math.round(band.value)
        color: Math.round(band.value) === 0 ? window.txtFaint : window.accentSoft
        font.pixelSize: 12
        font.weight: Font.DemiBold
        Behavior on color { ColorAnimation { duration: window.tFast } }
    }

    Slider {
        id: vs
        Layout.alignment: Qt.AlignHCenter
        Layout.fillHeight: true
        orientation: Qt.Vertical
        from: band.from
        to: band.to
        stepSize: band.stepSize
        value: band.value
        Connections {
            target: controller
            function onStateChanged() { vs.value = Qt.binding(function() { return band.value }) }
        }
        implicitWidth: 34
        hoverEnabled: true
        onMoved: band.moved(value)

        background: Rectangle {
            x: vs.leftPadding + vs.availableWidth / 2 - width / 2
            y: vs.topPadding
            width: 6
            height: vs.availableHeight
            radius: 3
            color: window.surfaceSunk
            border.width: 1
            border.color: window.line

            // The zero line. Small detail, big legibility win.
            Rectangle {
                width: 14
                height: 1
                x: -4
                y: parent.height * (1 - band.zeroPosition)
                color: window.lineHi
            }

            Rectangle {
                readonly property real p: 1 - vs.visualPosition
                width: parent.width
                y: parent.height * (1 - Math.max(band.zeroPosition, p))
                height: parent.height * Math.abs(p - band.zeroPosition)
                radius: 3
                gradient: Gradient {
                    GradientStop { position: 0.0; color: window.accentSoft }
                    GradientStop { position: 1.0; color: window.accent }
                }
            }
        }

        handle: Rectangle {
            x: vs.leftPadding + vs.availableWidth / 2 - width / 2
            y: vs.topPadding + vs.visualPosition * (vs.availableHeight - height)
            width: 20
            height: 20
            radius: 10
            color: "white"
            border.width: 2
            border.color: window.accent
            scale: vs.pressed ? 1.22 : (vs.hovered ? 1.1 : 1.0)
            Behavior on scale {
                NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 2.5 }
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        Layout.alignment: Qt.AlignHCenter
        text: band.label
        color: window.txtFaint
        font.pixelSize: 10
        font.letterSpacing: 0.6
    }
}
