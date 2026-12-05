import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Tokens (colors, motion, icons) live on the window in Main.qml and are
// reached through the "window" id of the enclosing component scope.

// Dark drop-down. Like NeoSwitch, it falls back to the device-confirmed
// index after every state update, so a refused change does not stick.
ComboBox {
    id: combo
    property int confirmedIndex: -1
    currentIndex: confirmedIndex
    Connections {
        target: controller
        function onStateChanged() { combo.currentIndex = Qt.binding(function() { return combo.confirmedIndex }) }
    }
    implicitWidth: 160
    implicitHeight: 36
    hoverEnabled: true

    background: Rectangle {
        radius: 10
        color: combo.hovered ? window.surfaceHi : window.surfaceSunk
        border.width: 1
        border.color: combo.hovered ? window.lineHi : window.line
        Behavior on color { ColorAnimation { duration: window.tFast } }
    }
    contentItem: Text {
        textFormat: Text.PlainText
        leftPadding: 12
        rightPadding: 28
        text: combo.displayText
        color: combo.enabled ? window.txt : window.txtFaint
        font.pixelSize: 13
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Glyph {
        x: combo.width - width - 11
        y: combo.height / 2 - height / 2
        size: 14
        color: window.txtFaint
        path: window.icons.chevron
        rotation: combo.popup.visible ? 180 : 0
        Behavior on rotation { NumberAnimation { duration: window.tBase } }
    }
    delegate: ItemDelegate {
        id: option
        required property int index
        required property var modelData
        width: ListView.view ? ListView.view.width : combo.width
        highlighted: combo.highlightedIndex === index
        contentItem: Text {
            textFormat: Text.PlainText
            text: combo.textRole ? option.modelData[combo.textRole] : option.modelData
            color: option.index === combo.currentIndex ? window.accentSoft : window.txt
            font.pixelSize: 13
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 8
            color: option.highlighted ? window.surfaceHi : "transparent"
        }
    }
    popup: Popup {
        y: combo.height + 4
        width: combo.width
        padding: 4
        implicitHeight: Math.min(contentItem.implicitHeight + 8, 320)
        background: Rectangle {
            radius: 10
            color: window.surface
            border.width: 1
            border.color: window.lineHi
        }
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: combo.popup.visible ? combo.delegateModel : null
            currentIndex: combo.highlightedIndex
        }
    }
}
