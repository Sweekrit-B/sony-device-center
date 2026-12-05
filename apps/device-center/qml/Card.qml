import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes

// Tokens (colors, motion, icons) live on the window in Main.qml and are
// reached through the "window" id of the enclosing component scope.
// Elevated card. Gradient fakes a top light source; hairline defines the edge.
Rectangle {
    id: card
    property bool active: false
    property bool hovered: false
    radius: 18
    border.width: 1
    border.color: active ? Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.55)
                : hovered ? window.lineHi : window.line
    gradient: Gradient {
        GradientStop { position: 0.0; color: card.hovered ? window.surfaceHi : window.surface }
        GradientStop { position: 1.0; color: window.surfaceSunk }
    }
    Behavior on border.color { ColorAnimation { duration: window.tBase } }
}
