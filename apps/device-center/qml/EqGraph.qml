import QtQuick

// Tokens (colors, motion, icons) live on the window in Main.qml and are
// reached through the "window" id of the enclosing component scope.

// Line-graph equalizer. Drag a point up or down, or focus the graph and use the
// arrow keys; the new value is sent on release. When auto EQ is on, a dashed
// line shows the curve it started from and each band shows how far it moved.
Item {
    id: graph
    property var values: []
    property var base: []            // curve before auto EQ; empty when off
    property var labels: []
    property real from: -10
    property real to: 10
    property real flat: 0            // the "no change" level, drawn as the centre line
    property bool signedValues: true
    signal moved(int index, int value)

    readonly property int count: labels.length
    readonly property bool hasBase: base !== undefined && base.length === count
    readonly property real plotTop: 26
    readonly property real plotBottom: height - 44
    property int dragIndex: -1
    property int dragValue: 0
    property int focusIndex: 0

    function valueAt(i) { return i === dragIndex ? dragValue : (values[i] !== undefined ? values[i] : flat) }
    function xAt(i) { var pad = 24; return count > 1 ? pad + i * (width - 2 * pad) / (count - 1) : width / 2 }
    function yAt(v) { return plotTop + (to - v) / (to - from) * (plotBottom - plotTop) }
    function valueAtY(y) { return Math.max(from, Math.min(to, Math.round(to - (y - plotTop) / (plotBottom - plotTop) * (to - from)))) }
    function nearest(x) {
        var best = 0
        for (var i = 1; i < count; ++i) if (Math.abs(xAt(i) - x) < Math.abs(xAt(best) - x)) best = i
        return best
    }
    function shown(v) { return (signedValues && v > 0 ? "+" : "") + v }
    function change(i) { return hasBase ? valueAt(i) - base[i] : 0 }
    function step(delta) {
        var v = Math.max(from, Math.min(to, valueAt(focusIndex) + delta))
        if (v !== valueAt(focusIndex)) moved(focusIndex, v)
    }

    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: count ? "Equalizer " + labels[focusIndex] + " band, " + shown(valueAt(focusIndex))
                             + (hasBase ? ", was " + shown(base[focusIndex]) : "") : "Equalizer"
    Keys.onLeftPressed: focusIndex = Math.max(0, focusIndex - 1)
    Keys.onRightPressed: focusIndex = Math.min(count - 1, focusIndex + 1)
    Keys.onUpPressed: step(1)
    Keys.onDownPressed: step(-1)

    onValuesChanged: canvas.requestPaint()
    onBaseChanged: canvas.requestPaint()
    onDragValueChanged: canvas.requestPaint()
    onDragIndexChanged: canvas.requestPaint()
    onFocusIndexChanged: canvas.requestPaint()
    onActiveFocusChanged: canvas.requestPaint()
    onWidthChanged: canvas.requestPaint()
    onHeightChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            if (graph.count === 0) return
            var left = graph.xAt(0), right = graph.xAt(graph.count - 1)

            // Top, bottom and the flat line.
            ctx.lineWidth = 1
            ctx.strokeStyle = window.line
            for (var g of [graph.from, graph.to]) {
                ctx.beginPath(); ctx.moveTo(left, graph.yAt(g)); ctx.lineTo(right, graph.yAt(g)); ctx.stroke()
            }
            ctx.strokeStyle = window.lineHi
            ctx.beginPath(); ctx.moveTo(left, graph.yAt(graph.flat)); ctx.lineTo(right, graph.yAt(graph.flat)); ctx.stroke()
            for (var c = 0; c < graph.count; ++c) {
                ctx.strokeStyle = window.line
                ctx.beginPath(); ctx.moveTo(graph.xAt(c), graph.yAt(graph.to)); ctx.lineTo(graph.xAt(c), graph.yAt(graph.from)); ctx.stroke()
            }

            // Shaded area between the curve and the flat line.
            var fill = ctx.createLinearGradient(0, graph.plotTop, 0, graph.plotBottom)
            fill.addColorStop(0, Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.28))
            fill.addColorStop(1, Qt.rgba(window.accent.r, window.accent.g, window.accent.b, 0.04))
            ctx.fillStyle = fill
            ctx.beginPath()
            ctx.moveTo(left, graph.yAt(graph.flat))
            for (var a = 0; a < graph.count; ++a) ctx.lineTo(graph.xAt(a), graph.yAt(graph.valueAt(a)))
            ctx.lineTo(right, graph.yAt(graph.flat))
            ctx.closePath(); ctx.fill()

            // Curve before auto EQ, dashed.
            if (graph.hasBase) {
                ctx.strokeStyle = window.txtDim
                ctx.lineWidth = 1.5
                ctx.setLineDash([4, 4])
                ctx.beginPath()
                for (var b = 0; b < graph.count; ++b) {
                    if (b === 0) ctx.moveTo(graph.xAt(b), graph.yAt(graph.base[b]))
                    else ctx.lineTo(graph.xAt(b), graph.yAt(graph.base[b]))
                }
                ctx.stroke()
                ctx.setLineDash([])
            }

            // Current curve.
            ctx.strokeStyle = window.accentSoft
            ctx.lineWidth = 2.5
            ctx.lineJoin = "round"
            ctx.beginPath()
            for (var i = 0; i < graph.count; ++i) {
                if (i === 0) ctx.moveTo(graph.xAt(i), graph.yAt(graph.valueAt(i)))
                else ctx.lineTo(graph.xAt(i), graph.yAt(graph.valueAt(i)))
            }
            ctx.stroke()

            // Points; the dragged or keyboard-focused one is larger.
            for (var p = 0; p < graph.count; ++p) {
                var big = p === graph.dragIndex || (graph.activeFocus && p === graph.focusIndex)
                ctx.beginPath()
                ctx.arc(graph.xAt(p), graph.yAt(graph.valueAt(p)), big ? 8 : 6, 0, 2 * Math.PI)
                ctx.fillStyle = "white"; ctx.fill()
                ctx.lineWidth = 2; ctx.strokeStyle = window.accent; ctx.stroke()
            }
        }
    }

    // Value above each point, band name and change below.
    Repeater {
        model: graph.count
        delegate: Item {
            required property int index
            Text {
                textFormat: Text.PlainText
                x: graph.xAt(index) - width / 2
                y: graph.yAt(graph.valueAt(index)) - 24
                text: graph.shown(graph.valueAt(index))
                color: graph.valueAt(index) === graph.flat ? window.txtFaint : window.accentSoft
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }
            Text {
                textFormat: Text.PlainText
                x: graph.xAt(index) - width / 2
                y: graph.plotBottom + 10
                text: graph.labels[index]
                color: window.txtFaint
                font.pixelSize: 10
                font.letterSpacing: 0.6
            }
            Text {
                visible: graph.hasBase
                textFormat: Text.PlainText
                x: graph.xAt(index) - width / 2
                y: graph.plotBottom + 25
                text: graph.change(index) === 0 ? "·" : (graph.change(index) > 0 ? "+" : "") + graph.change(index)
                color: graph.change(index) === 0 ? window.txtFaint : window.ambientWarm
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function(mouse) {
            graph.forceActiveFocus()
            graph.focusIndex = graph.nearest(mouse.x)
            graph.dragValue = graph.valueAtY(mouse.y)
            graph.dragIndex = graph.focusIndex
        }
        onPositionChanged: function(mouse) { if (pressed) graph.dragValue = graph.valueAtY(mouse.y) }
        onReleased: {
            var i = graph.dragIndex, v = graph.dragValue
            graph.dragIndex = -1
            if (v !== graph.values[i]) graph.moved(i, v)
        }
        onCanceled: graph.dragIndex = -1
    }
}
