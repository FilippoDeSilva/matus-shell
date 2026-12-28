pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows

// Shared preset style picker and adaptive surface controls for styleable background widgets
ColumnLayout {
    id: root

    required property var configNode
    property string logLabel: "Widget preset"
    property bool first: false
    property bool last: false
    property var tone: null
    property string iconName: "category"
    property string title: "Preset"
    property string subtitle: "Wallpaper, Material, frosted Blur, or Liquid Glass surface"
    property bool showRimControls: true

    function _applyStyle(index: int) {
        if (!root.configNode)
            return
        var node = root.configNode
        var prevStyle = node.style
        var nextStyle = MatusWidgetRegistry.widgetStyleModel[index].value
        if (prevStyle === nextStyle)
            return
        if (MatusEditMode.active) {
            MatusEditMode.historyPush({
                undo: () => {
                    node.style = prevStyle
                },
                redo: () => {
                    node.style = nextStyle
                }
            })
        }
        node.style = nextStyle
        MatusLogger.log("Set", root.logLabel + ": " + nextStyle)
    }

    spacing: Math.round(2 * Theming.spacingMultiplier)

    // Style preset selector row
    MatusConnectedRow {
        Layout.fillWidth: true
        first: root.first
        last: false
        tone: root.tone
        interactive: false
        iconName: root.iconName
        title: root.title
        subtitle: root.subtitle
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: MatusWidgetRegistry.widgetStyleModel
                currentIndex: MatusWidgetRegistry.widgetStyleIndex(root.configNode ? root.configNode.style : "material")
                onSelected: function (index) {
                    root._applyStyle(index)
                }
            }
        ]
    }

    // Adaptive per-widget Border or Liquid Glass controls
    WidgetSurfaceControls {
        Layout.fillWidth: true
        configNode: root.configNode
        logLabel: root.logLabel
        tone: root.tone
        last: root.last
        showRimControls: root.showRimControls
    }
}
