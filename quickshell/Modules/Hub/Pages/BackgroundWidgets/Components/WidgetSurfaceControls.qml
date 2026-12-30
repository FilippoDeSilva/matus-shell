pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Modules.Hub.Components

// Adaptive per-widget border (Material/Wallpaper/Blur) or Liquid Glass rim controls
ColumnLayout {
    id: root

    required property var configNode
    property string logLabel: "Widget"
    property var tone: null
    property bool last: false
    property bool showRimControls: true
    property bool connectTop: true

    readonly property string _normalizedStyle: MatusWidgetRegistry.normalizeWidgetStyle(root.configNode ? root.configNode.style : "material")
    readonly property bool _isLiquid: root._normalizedStyle === "liquid"
    readonly property bool _compactGrid: root.width > 0 && root.width < Math.round(580 * Theming.paddingMultiplier)

    readonly property var _borderColorRoles: MatusWidgetRegistry.widgetBorderColorRoles
    readonly property bool _showBorders: (root.configNode && root.configNode.showBorders !== undefined) ? Boolean(root.configNode.showBorders) : false
    readonly property int _borderWidth: (root.configNode && root.configNode.borderWidth !== undefined) ? Math.max(1, Math.min(4, Math.round(root.configNode.borderWidth))) : 2
    readonly property real _borderOpacity: (root.configNode && root.configNode.borderOpacity !== undefined) ? root.configNode.borderOpacity : 0.3
    readonly property string _borderColorRole: {
        var raw = (root.configNode && root.configNode.borderColorRole !== undefined) ? root.configNode.borderColorRole : "primary"
        return MatusWidgetRegistry.isExplicitBorderColorRole(raw) ? raw : "primary"
    }

    readonly property string _liquidPreset: (root.configNode && root.configNode.liquidGlassPreset !== undefined) ? root.configNode.liquidGlassPreset : "liquid"
    readonly property bool _rimEnabled: (root.configNode && root.configNode.liquidGlassRimEnabled !== undefined) ? Boolean(root.configNode.liquidGlassRimEnabled) : true
    readonly property string _rimStyle: (root.configNode && root.configNode.liquidGlassRimStyle !== undefined) ? root.configNode.liquidGlassRimStyle : "specular"
    readonly property int _rimWidth: (root.configNode && root.configNode.liquidGlassRimWidth !== undefined) ? Math.max(1, Math.min(3, Math.round(root.configNode.liquidGlassRimWidth))) : 1
    readonly property real _rimStrength: (root.configNode && root.configNode.liquidGlassRimStrength !== undefined) ? root.configNode.liquidGlassRimStrength : 1.0
    readonly property string _rimColor: (root.configNode && root.configNode.liquidGlassRimColor !== undefined) ? root.configNode.liquidGlassRimColor : "white"

    function _setNodeValue(key: string, nextValue: var, logName: string) {
        if (!root.configNode)
            return
        var node = root.configNode
        var prevValue = node[key]
        if (typeof prevValue === "number" && typeof nextValue === "number") {
            if (Math.abs(prevValue - nextValue) < 0.001)
                return
        } else if (prevValue === nextValue) {
            return
        }
        if (MatusEditMode.active) {
            MatusEditMode.historyPush({
                undo: () => {
                    node[key] = prevValue
                },
                redo: () => {
                    node[key] = nextValue
                }
            })
        }
        node[key] = nextValue
        MatusLogger.log("Set", root.logLabel + " " + logName + ": " + nextValue)
    }

    spacing: Math.round(2 * Theming.spacingMultiplier)

    // Border toggle (Material / Wallpaper / Blur)
    MatusToggleRow {
        Layout.fillWidth: true
        visible: !root._isLiquid
        first: !root.connectTop
        last: !root._showBorders
        tone: root.tone
        iconName: "border_outer"
        title: "Enable borders"
        subtitle: "Flat frame border for Material, Wallpaper, and Blur"
        active: root._showBorders
        checked: root._showBorders
        onToggled: root._setNodeValue("showBorders", !root._showBorders, "show borders")
    }

    // Border thickness stepper
    MatusStepperRow {
        Layout.fillWidth: true
        visible: !root._isLiquid && root._showBorders
        first: false
        last: false
        tone: root.tone
        iconName: "line_weight"
        title: "Border thickness"
        subtitle: "Outer widget frame width (1–4 px)"
        from: 1
        to: 4
        stepSize: 1
        suffix: " px"
        defaultValue: 2
        value: root._borderWidth
        onValueModified: function (newValue) {
            root._setNodeValue("borderWidth", Math.max(1, Math.min(4, Math.round(newValue))), "border width")
        }
        onResetClicked: root._setNodeValue("borderWidth", 2, "border width")
    }

    // Border opacity stepper
    MatusStepperRow {
        Layout.fillWidth: true
        visible: !root._isLiquid && root._showBorders
        first: false
        last: false
        tone: root.tone
        iconName: "opacity"
        title: "Border opacity"
        subtitle: "Transparency of the widget border outline"
        from: 0
        to: 100
        stepSize: 10
        suffix: "%"
        defaultValue: 30
        value: Math.round(root._borderOpacity * 100)
        onValueModified: function (newValue) {
            root._setNodeValue("borderOpacity", Math.round(newValue) / 100, "border opacity")
        }
        onResetClicked: root._setNodeValue("borderOpacity", 0.3, "border opacity")
    }

    // Border colour swatch grid
    HubColorRoleGrid {
        Layout.fillWidth: true
        visible: !root._isLiquid && root._showBorders
        first: false
        last: true
        tone: root.tone
        title: "Border colour"
        roles: root._borderColorRoles
        activeRole: root._borderColorRole
        resolveColor: role => Theming.resolveShellBorderColor(role)
        onRoleSelected: function (role) {
            MatusSoundService.playUi("ui-click")
            root._setNodeValue("borderColorRole", role, "border colour")
        }
    }

    // Liquid Glass preset and specular rim controls
    HubLiquidGlassControls {
        Layout.fillWidth: true
        visible: root._isLiquid
        tone: root.tone
        compactGrid: root._compactGrid
        connectTop: true
        cardTopMargin: 0
        showRimSection: root.showRimControls
        preset: root._liquidPreset
        rimEnabled: root._rimEnabled
        rimStyle: root._rimStyle
        rimWidth: root._rimWidth
        rimStrength: root._rimStrength
        rimColor: root._rimColor
        onPresetSelected: function (value) {
            root._setNodeValue("liquidGlassPreset", value, "glass preset")
        }
        onRimEnabledToggled: function (enabled) {
            root._setNodeValue("liquidGlassRimEnabled", enabled, "specular rim")
        }
        onRimStyleSelected: function (value) {
            root._setNodeValue("liquidGlassRimStyle", value, "rim style")
        }
        onRimWidthModified: function (width) {
            root._setNodeValue("liquidGlassRimWidth", width, "rim width")
        }
        onRimStrengthModified: function (strength) {
            root._setNodeValue("liquidGlassRimStrength", strength, "rim strength")
        }
        onRimColorSelected: function (role) {
            MatusSoundService.playUi("ui-click")
            root._setNodeValue("liquidGlassRimColor", role, "rim colour")
        }
    }
}
