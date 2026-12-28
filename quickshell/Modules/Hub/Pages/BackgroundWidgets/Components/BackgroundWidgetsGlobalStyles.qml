pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows

// Shared global style preset and shadow controls for background widgets
ColumnLayout {
    id: root

    property var tone: null

    readonly property var _globalStyleModel: MatusWidgetRegistry.widgetStyleModel.concat([
        {
            "text": "Custom",
            "value": "custom"
        }
    ])

    // Holds the selector on the target preset while batch config writes land,
    // so the highlight does not flap through "Custom" after intermediate writes.
    property bool _applyingGlobalStyle: false
    property int _pendingGlobalStyleIndex: 0

    function _styledNodes() {
        var bw = MatusConfig.backgroundWidgets
        return [bw.clock.cookie, bw.clock.shape, bw.clock.oval, bw.clock.stackedCard, bw.clock.world, bw.weather.card, bw.weather.pill, bw.weather.sun, bw.weather.widget, bw.calendar, bw.todo, bw.notes, bw.timers, bw.resources, bw.expressiveResources, bw.usercard, bw.media]
    }

    function _globalStyleIndex(): int {
        if (root._applyingGlobalStyle)
            return root._pendingGlobalStyleIndex
        var nodes = root._styledNodes()
        var first = MatusWidgetRegistry.normalizeWidgetStyle(nodes[0].style)
        for (var i = 1; i < nodes.length; i++) {
            if (MatusWidgetRegistry.normalizeWidgetStyle(nodes[i].style) !== first)
                return root._globalStyleModel.length - 1
        }
        for (var j = 0; j < root._globalStyleModel.length; j++) {
            if (root._globalStyleModel[j].value === first)
                return j
        }
        return root._globalStyleModel.length - 1
    }

    function _writeGlobalStyle(nodes, styles) {
        root._applyingGlobalStyle = true
        for (var i = 0; i < nodes.length; i++)
            nodes[i].style = styles[i]
        root._applyingGlobalStyle = false
    }

    function _applyGlobalStyle(index: int) {
        if (index === root._globalStyleModel.length - 1)
            return
        root._pendingGlobalStyleIndex = index
        var style = root._globalStyleModel[index].value
        var nodes = root._styledNodes()
        var prevStyles = []
        var nextStyles = []
        for (var i = 0; i < nodes.length; i++) {
            prevStyles.push(nodes[i].style)
            nextStyles.push(style)
        }
        if (MatusEditMode.active) {
            MatusEditMode.historyPush({
                undo: () => root._writeGlobalStyle(nodes, prevStyles),
                redo: () => root._writeGlobalStyle(nodes, nextStyles)
            })
        }
        root._writeGlobalStyle(nodes, nextStyles)
        MatusLogger.log("Set", "Global widget style: " + style)
    }

    spacing: Math.round(2 * Theming.spacingMultiplier)

    // Global widget style preset
    MatusConnectedRow {
        Layout.fillWidth: true
        first: true
        tone: root.tone
        interactive: false
        active: true
        iconName: "style"
        title: "Widget style"
        subtitle: "One preset for every widget. Per-widget overrides show as Custom."

        rightChildren: [
            MatusSplitButton {
                model: root._globalStyleModel
                currentIndex: root._globalStyleIndex()
                onSelected: index => root._applyGlobalStyle(index)
            }
        ]
    }

    // Global widget shadow toggle
    MatusToggleRow {
        Layout.fillWidth: true
        last: true
        tone: root.tone
        configKey: "backgroundWidgets.showShadows"
        iconName: "shadow"
        title: "Enable shadows"
        subtitle: "Cast a soft drop shadow behind widget cards and shapes"
        active: MatusConfig.backgroundWidgets.showShadows
        checked: MatusConfig.backgroundWidgets.showShadows
    }
}
