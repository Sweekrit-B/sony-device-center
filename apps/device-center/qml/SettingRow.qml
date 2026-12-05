import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Tokens (colors, motion, icons) live on the window in Main.qml and are
// reached through the "window" id of the enclosing component scope.

// Label and optional detail on the left, one control on the right.
RowLayout {
    id: row
    property string label: ""
    property string detail: ""
    default property alias control: slot.data
    Layout.fillWidth: true
    spacing: 12

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2
        Text {
            Layout.fillWidth: true
            textFormat: Text.PlainText
            text: row.label
            color: row.enabled ? window.txt : window.txtFaint
            font.pixelSize: 13
            font.weight: Font.Medium
        }
        Text {
            Layout.fillWidth: true
            visible: row.detail.length > 0
            textFormat: Text.PlainText
            text: row.detail
            color: window.txtFaint
            font.pixelSize: 11
            wrapMode: Text.WordWrap
        }
    }
    Item {
        id: slot
        implicitWidth: childrenRect.width
        implicitHeight: childrenRect.height
    }
}
