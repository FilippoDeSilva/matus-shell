pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core

// Card container that switches cleanly between a Material Rectangle and a Liquid Glass surface.
Rectangle {
    id: root

    property string preset: ""
    property bool rimEnabled: root.preset === ""
    property color tint: Theming.surface
    property color materialColor: root.tint
    property real materialBorderWidth: 0
    property color materialBorderColor: "transparent"
    property Item backdrop: null
    property bool autoTrackScenePos: true
    property real screenX: root._sceneX
    property real screenY: root._sceneY
    property Item scrollView: null

    property real _sceneX: 0
    property real _sceneY: 0

    function syncScenePos() {
        if (!root.autoTrackScenePos || !root.visible || !Theming.liquidGlassActive)
            return
        const content = root.QsWindow?.contentItem
        if (!content)
            return
        const p = root.mapToItem(content, 0, 0)
        if (Math.abs(p.x - root._sceneX) > 0.5)
            root._sceneX = p.x
        if (Math.abs(p.y - root._sceneY) > 0.5)
            root._sceneY = p.y
    }

    radius: Theming.radiusLg
    color: Theming.liquidGlassActive ? "transparent" : root.materialColor
    border.width: Theming.liquidGlassActive ? 0 : root.materialBorderWidth
    border.color: root.materialBorderColor

    onXChanged: root.syncScenePos()
    onYChanged: root.syncScenePos()
    onWidthChanged: root.syncScenePos()
    onHeightChanged: root.syncScenePos()
    onVisibleChanged: {
        if (visible)
            Qt.callLater(root.syncScenePos)
    }

    Component.onCompleted: Qt.callLater(root.syncScenePos)

    Connections {
        function onContentYChanged() {
            root.syncScenePos()
        }

        target: root.scrollView
        enabled: Theming.liquidGlassActive && root.visible && root.autoTrackScenePos && root.scrollView !== null
    }

    MatusLiquidGlass {
        anchors.fill: parent
        visible: Theming.liquidGlassActive
        preset: root.preset
        rimEnabled: root.rimEnabled
        backdrop: root.backdrop
        radius: root.radius
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomRightRadius: root.bottomRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        tint: root.tint
        screenX: root.screenX
        screenY: root.screenY

        onVisibleChanged: {
            if (visible)
                Qt.callLater(root.syncScenePos)
        }
    }
}
