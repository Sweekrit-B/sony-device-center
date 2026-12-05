import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes

// Tokens (colors, motion, icons) live on the window in Main.qml and are
// reached through the "window" id of the enclosing component scope.
// Stroked SVG glyph. One string may hold several subpaths.
Item {
    id: glyph
    property string path: ""
    property real size: 18
    property color color: window.txtDim
    property real weight: 1.8
    implicitWidth: size
    implicitHeight: size

    Shape {
        anchors.fill: parent
        antialiasing: true
        ShapePath {
            strokeColor: glyph.color
            // Path.scale scales geometry only — strokeWidth is already in
            // item pixels, so pre-multiplying it just makes icons look faint.
            strokeWidth: glyph.weight
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            scale: Qt.size(glyph.size / 24, glyph.size / 24)
            PathSvg { path: glyph.path }
        }
    }
    Behavior on color { ColorAnimation { duration: window.tFast } }
}
