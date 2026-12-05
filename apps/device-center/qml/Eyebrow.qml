import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes

// Tokens (colors, motion, icons) live on the window in Main.qml and are
// reached through the "window" id of the enclosing component scope.
// Small uppercase label. Letter-spacing is what makes it read as deliberate.
Text {
    textFormat: Text.PlainText
    color: window.txtFaint
    font.pixelSize: 10
    font.bold: true
    font.letterSpacing: 1.4
    font.capitalization: Font.AllUppercase
}
