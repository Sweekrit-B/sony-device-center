import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes

// Tokens (colors, motion, icons) live on the window in Main.qml and are
// reached through the "window" id of the enclosing component scope.
// Horizontal slider with a gradient fill and a handle that reacts.
Slider {
    id: sl
    property real confirmedValue: 0
    value: confirmedValue
    Connections {
        target: controller
        function onStateChanged() { sl.value = Qt.binding(function() { return sl.confirmedValue }) }
    }
    implicitHeight: 26
    hoverEnabled: true

    background: Rectangle {
        x: sl.leftPadding
        y: sl.topPadding + sl.availableHeight / 2 - height / 2
        width: sl.availableWidth
        height: 6
        radius: 3
        color: window.surfaceSunk
        border.width: 1
        border.color: window.line

        Rectangle {
            width: sl.visualPosition * parent.width
            height: parent.height
            radius: 3
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: window.accent }
                GradientStop { position: 1.0; color: window.accentSoft }
            }
        }
    }

    handle: Rectangle {
        x: sl.leftPadding + sl.visualPosition * (sl.availableWidth - width)
        y: sl.topPadding + sl.availableHeight / 2 - height / 2
        width: 18
        height: 18
        radius: 9
        color: "white"
        border.width: 2
        border.color: window.accent
        scale: sl.pressed ? 1.25 : (sl.hovered ? 1.12 : 1.0)
        Behavior on scale {
            NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 2.5 }
        }
    }
}
