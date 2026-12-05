import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Tokens (colors, motion, icons) live on the window in Main.qml and are
// reached through the "window" id of the enclosing component scope.

// A titled card. Children go below the title, one row each.
Card {
    id: section
    property string title: ""
    default property alias content: body.data
    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + 40

    ColumnLayout {
        id: column
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 20 }
        spacing: 14
        Eyebrow { text: section.title }
        ColumnLayout {
            id: body
            Layout.fillWidth: true
            spacing: 14
        }
    }
}
