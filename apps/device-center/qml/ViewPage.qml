import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes

// Tokens (colors, motion, icons) live on the window in Main.qml and are
// reached through the "window" id of the enclosing component scope.
// Every view enters the same way. Consistency is the whole point.
Item {
    id: page
    default property alias pageData: inner.data

    Item {
        id: inner
        width: parent.width
        height: parent.height
        opacity: 0
    }

    ParallelAnimation {
        id: entrance
        NumberAnimation { target: inner; property: "opacity"; from: 0; to: 1; duration: window.tBase + 60; easing.type: Easing.OutQuad }
        NumberAnimation { target: inner; property: "y"; from: 16; to: 0; duration: window.tSlow; easing.type: Easing.OutCubic }
    }

    onVisibleChanged: if (visible) entrance.restart()
    Component.onCompleted: if (visible) entrance.restart()
}
