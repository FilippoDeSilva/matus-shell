pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub.Components

// Adaptive per-widget border (Material/Wallpaper/Blur) or Liquid Glass rim controls
ColumnLayout {
    id: root

    required property var configNode
    property string logLabel: "Widget"
    property var tone: null
    property bool last: false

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

    readonly property var _liquidGlassPresets: [
        {
            "label": "Liquid Glass",
            "value": "liquid",
            "desc": "Balanced lens",
            "icon": "water_drop",
            "restShape": MaterialShape.Shape.Circle,
            "morphShape": MaterialShape.Shape.SoftBurst
        },
        {
            "label": "Clear",
            "value": "clear",
            "desc": "Crisp refraction",
            "icon": "lens_blur",
            "restShape": MaterialShape.Shape.Cookie6Sided,
            "morphShape": MaterialShape.Shape.Cookie9Sided
        },
        {
            "label": "Soft",
            "value": "soft",
            "desc": "Dreamy diffusion",
            "icon": "blur_on",
            "restShape": MaterialShape.Shape.Cookie4Sided,
            "morphShape": MaterialShape.Shape.Cookie12Sided
        },
        {
            "label": "Frosted",
            "value": "frosted",
            "desc": "Matte glass",
            "icon": "ac_unit",
            "restShape": MaterialShape.Shape.Cookie9Sided,
            "morphShape": MaterialShape.Shape.Sunny
        },
        {
            "label": "Drop",
            "value": "drop",
            "desc": "Deep bevel",
            "icon": "bubble_chart",
            "restShape": MaterialShape.Shape.Cookie7Sided,
            "morphShape": MaterialShape.Shape.SoftBurst
        }
    ]
    readonly property var _liquidGlassRimStyles: [
        {
            "label": "Specular",
            "value": "specular",
            "desc": "Top-lit lip",
            "fullDesc": "Top-lit reflection & glass lip",
            "icon": "flare",
            "restShape": MaterialShape.Shape.Circle,
            "morphShape": MaterialShape.Shape.SoftBurst
        },
        {
            "label": "Hairline",
            "value": "hairline",
            "desc": "Even outline",
            "fullDesc": "Even subtle glass outline",
            "icon": "border_outer",
            "restShape": MaterialShape.Shape.Cookie6Sided,
            "morphShape": MaterialShape.Shape.Cookie9Sided
        },
        {
            "label": "Soft glow",
            "value": "soft",
            "desc": "Gentle catch",
            "fullDesc": "Gentle top edge catch",
            "icon": "light_mode",
            "restShape": MaterialShape.Shape.Cookie4Sided,
            "morphShape": MaterialShape.Shape.Cookie12Sided
        },
        {
            "label": "Crisp lens",
            "value": "prism",
            "desc": "Crystal bevel",
            "fullDesc": "Pronounced cut-crystal bevel",
            "icon": "diamond",
            "restShape": MaterialShape.Shape.Cookie7Sided,
            "morphShape": MaterialShape.Shape.SoftBurst
        },
        {
            "label": "Matte edge",
            "value": "frosted",
            "desc": "Diffused rim",
            "fullDesc": "Diffused frosted rim",
            "icon": "blur_on",
            "restShape": MaterialShape.Shape.Cookie9Sided,
            "morphShape": MaterialShape.Shape.Sunny
        }
    ]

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
        last: root.last && !root._showBorders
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
        last: root.last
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
    HubIllustratorCard {
        id: borderColorCard

        Layout.fillWidth: true
        Layout.topMargin: Math.round(6 * Theming.spacingMultiplier)
        visible: !root._isLiquid && root._showBorders
        tone: root.tone
        icon: "palette"
        title: "Border colour"
        subtitle: root._borderColorRoles.find(role => role.role === root._borderColorRole)?.label ?? "Primary"

        GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: Math.round(10 * Theming.spacingMultiplier)
            rowSpacing: Math.round(10 * Theming.spacingMultiplier)

            Repeater {
                model: root._borderColorRoles

                delegate: GridTile {
                    id: borderSwatchTile

                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(84 * Theming.paddingMultiplier)
                    tone: borderColorCard.effTone
                    active: root._borderColorRole === modelData.role
                    onClicked: {
                        MatusSoundService.playUi("ui-click")
                        root._setNodeValue("borderColorRole", modelData.role, "border colour")
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusColorSwatch {
                            anchors.horizontalCenter: parent.horizontalCenter
                            colors: [Theming.resolveShellBorderColor(borderSwatchTile.modelData.role)]
                        }

                        MatusText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: borderSwatchTile.modelData.label
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.Medium
                            color: borderSwatchTile.active ? borderColorCard.effTone.accOn : borderColorCard.effTone.on

                            Behavior on color {
                                MatusColorAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Liquid Glass preset selector
    HubIllustratorCard {
        id: liquidPresetCard

        Layout.fillWidth: true
        Layout.topMargin: Math.round(6 * Theming.spacingMultiplier)
        visible: root._isLiquid
        tone: root.tone
        icon: "water_drop"
        title: "Glass preset"
        subtitle: "Tune refraction depth, blur, and bevel sheen"

        HubOptionGrid {
            Layout.fillWidth: true
            tone: liquidPresetCard.effTone
            columns: root._compactGrid ? 3 : 5
            tileHeight: Math.round(92 * Theming.paddingMultiplier)
            currentValue: root._liquidPreset
            model: root._liquidGlassPresets
            useShapeIcon: true
            onSelected: function (value) {
                root._setNodeValue("liquidGlassPreset", value, "glass preset")
            }
        }
    }

    // Specular rim toggle
    MatusToggleRow {
        Layout.fillWidth: true
        visible: root._isLiquid
        last: root.last && !root._rimEnabled
        tone: root.tone
        iconName: "flare"
        title: "Specular rim"
        subtitle: "Specular highlight, hairline edge, and bottom lip"
        active: root._rimEnabled
        checked: root._rimEnabled
        onToggled: root._setNodeValue("liquidGlassRimEnabled", !root._rimEnabled, "specular rim")
    }

    // Liquid Glass rim style selector
    HubIllustratorCard {
        id: rimStyleCard

        Layout.fillWidth: true
        Layout.topMargin: Math.round(6 * Theming.spacingMultiplier)
        visible: root._isLiquid && root._rimEnabled
        tone: root.tone
        icon: "auto_awesome"
        title: "Rim style"
        subtitle: root._liquidGlassRimStyles.find(style => style.value === root._rimStyle)?.fullDesc ?? "Top-lit reflection & glass lip"

        HubOptionGrid {
            Layout.fillWidth: true
            tone: rimStyleCard.effTone
            columns: root._compactGrid ? 3 : 5
            tileHeight: Math.round(92 * Theming.paddingMultiplier)
            currentValue: root._rimStyle
            model: root._liquidGlassRimStyles
            useShapeIcon: true
            onSelected: function (value) {
                root._setNodeValue("liquidGlassRimStyle", value, "rim style")
            }
        }
    }

    // Liquid Glass rim width stepper
    MatusStepperRow {
        Layout.fillWidth: true
        visible: root._isLiquid && root._rimEnabled
        tone: root.tone
        iconName: "line_weight"
        title: "Rim width"
        subtitle: "Specular edge width on this widget (1–3 px)"
        from: 1
        to: 3
        stepSize: 1
        suffix: " px"
        defaultValue: 1
        value: root._rimWidth
        onValueModified: function (newValue) {
            root._setNodeValue("liquidGlassRimWidth", Math.max(1, Math.min(3, Math.round(newValue))), "rim width")
        }
        onResetClicked: root._setNodeValue("liquidGlassRimWidth", 1, "rim width")
    }

    // Liquid Glass rim strength slider
    MatusSliderRow {
        Layout.fillWidth: true
        visible: root._isLiquid && root._rimEnabled
        connected: true
        last: root.last
        tone: root.tone
        iconName: "brightness_6"
        title: "Rim strength"
        subtitle: "Strength of the specular rim, hairline, and bottom lip"
        mode: MatusSliderRow.Mode.Title
        minValue: 0
        maxValue: 200
        unit: "%"
        defaultValue: 100
        value: Math.round(root._rimStrength * 100)
        onSliderValueChanged: function (newValue) {
            root._setNodeValue("liquidGlassRimStrength", Math.round(newValue) / 100, "rim strength")
        }
        onResetClicked: root._setNodeValue("liquidGlassRimStrength", 1.0, "rim strength")
    }

    // Liquid Glass rim colour swatch grid
    HubIllustratorCard {
        id: rimColorCard

        Layout.fillWidth: true
        Layout.topMargin: Math.round(6 * Theming.spacingMultiplier)
        visible: root._isLiquid && root._rimEnabled
        tone: root.tone
        icon: "palette"
        title: "Rim colour"
        subtitle: Theming.liquidGlassRimColorRoles.find(role => role.role === root._rimColor)?.label ?? "White"

        GridLayout {
            Layout.fillWidth: true
            columns: 4
            columnSpacing: Math.round(10 * Theming.spacingMultiplier)
            rowSpacing: Math.round(10 * Theming.spacingMultiplier)

            Repeater {
                model: Theming.liquidGlassRimColorRoles

                delegate: GridTile {
                    id: rimSwatchTile

                    required property var modelData

                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.round(84 * Theming.paddingMultiplier)
                    tone: rimColorCard.effTone
                    active: root._rimColor === modelData.role
                    onClicked: {
                        MatusSoundService.playUi("ui-click")
                        root._setNodeValue("liquidGlassRimColor", modelData.role, "rim colour")
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusColorSwatch {
                            anchors.horizontalCenter: parent.horizontalCenter
                            colors: [Theming.resolveLiquidGlassRimColor(rimSwatchTile.modelData.role)]
                        }

                        MatusText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: rimSwatchTile.modelData.label
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.Medium
                            color: rimSwatchTile.active ? rimColorCard.effTone.accOn : rimColorCard.effTone.on

                            Behavior on color {
                                MatusColorAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
