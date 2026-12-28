pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Rows
import qs.Components.Shapes
import qs.Modules.Hub.Components

// Shared Liquid Glass preset and specular rim controls
ColumnLayout {
    id: root

    property string preset: "liquid"
    property bool rimEnabled: true
    property string rimStyle: "specular"
    property int rimWidth: 1
    property real rimStrength: 1.0
    property string rimColor: "white"
    property var tone: null
    property bool compactGrid: false
    property bool last: false
    property bool showPresetCard: true
    property bool showRimSection: true
    property bool revealActive: true
    property string configKeyPrefix: ""
    property string presetTitle: "Glass preset"
    property string presetSubtitle: "Tune refraction depth, blur, and bevel sheen"
    property string rimToggleTitle: "Specular rim"
    property string rimToggleSubtitle: "Specular highlight, hairline edge, and bottom lip"
    property string rimWidthTitle: "Rim width"
    property string rimWidthSubtitle: "Specular edge width on this widget (1–3 px)"
    property string rimStrengthTitle: "Rim strength"
    property string rimStrengthSubtitle: "Strength of the specular rim, hairline, and bottom lip"
    property real tileHeight: Math.round(92 * Theming.paddingMultiplier)
    property real cardTopMargin: Math.round(6 * Theming.spacingMultiplier)

    readonly property var liquidGlassPresets: [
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
    readonly property var liquidGlassRimStyles: [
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

    signal presetSelected(string value)
    signal rimEnabledToggled(bool enabled)
    signal rimStyleSelected(string value)
    signal rimWidthModified(int width)
    signal rimStrengthModified(real strength)
    signal rimColorSelected(string role)

    spacing: Math.round(2 * Theming.spacingMultiplier)

    // Liquid Glass preset selector
    HubIllustratorCard {
        id: liquidPresetCard

        Layout.fillWidth: true
        Layout.topMargin: root.cardTopMargin
        visible: root.showPresetCard
        tone: root.tone
        icon: "water_drop"
        title: root.presetTitle
        subtitle: root.presetSubtitle

        HubOptionGrid {
            Layout.fillWidth: true
            tone: liquidPresetCard.effTone
            columns: root.compactGrid ? 3 : 5
            tileHeight: root.tileHeight
            currentValue: root.preset
            model: root.liquidGlassPresets
            useShapeIcon: true
            onSelected: function (value) {
                root.presetSelected(value)
            }
        }
    }

    // Specular rim toggle
    MatusToggleRow {
        Layout.fillWidth: true
        visible: root.showRimSection
        last: root.last && !root.rimEnabled
        tone: root.tone
        configKey: root.configKeyPrefix !== "" ? root.configKeyPrefix + "liquidGlassRimEnabled" : ""
        iconName: "flare"
        title: root.rimToggleTitle
        subtitle: root.rimToggleSubtitle
        active: root.rimEnabled
        checked: root.rimEnabled
        onToggled: {
            if (root.configKeyPrefix === "")
                root.rimEnabledToggled(!root.rimEnabled)
        }
    }

    // Liquid Glass rim style selector
    HubIllustratorCard {
        id: rimStyleCard

        Layout.fillWidth: true
        Layout.topMargin: root.cardTopMargin
        visible: root.showRimSection && root.rimEnabled
        tone: root.tone
        icon: "auto_awesome"
        title: "Rim style"
        subtitle: root.liquidGlassRimStyles.find(style => style.value === root.rimStyle)?.fullDesc ?? "Top-lit reflection & glass lip"

        HubOptionGrid {
            Layout.fillWidth: true
            tone: rimStyleCard.effTone
            columns: root.compactGrid ? 3 : 5
            tileHeight: root.tileHeight
            currentValue: root.rimStyle
            model: root.liquidGlassRimStyles
            useShapeIcon: true
            onSelected: function (value) {
                root.rimStyleSelected(value)
            }
        }
    }

    // Liquid Glass rim width stepper
    MatusStepperRow {
        Layout.fillWidth: true
        visible: root.showRimSection && root.rimEnabled
        tone: root.tone
        configKey: root.configKeyPrefix !== "" ? root.configKeyPrefix + "liquidGlassRimWidth" : ""
        iconName: "line_weight"
        title: root.rimWidthTitle
        subtitle: root.rimWidthSubtitle
        from: 1
        to: 3
        stepSize: 1
        suffix: " px"
        defaultValue: 1
        value: Math.max(1, Math.min(3, Math.round(root.rimWidth)))
        onValueModified: function (newValue) {
            if (root.configKeyPrefix === "")
                root.rimWidthModified(Math.max(1, Math.min(3, Math.round(newValue))))
        }
        onResetClicked: {
            if (root.configKeyPrefix === "")
                root.rimWidthModified(1)
        }
    }

    // Liquid Glass rim strength slider
    MatusSliderRow {
        Layout.fillWidth: true
        visible: root.showRimSection && root.rimEnabled
        connected: true
        last: root.last
        tone: root.tone
        iconName: "brightness_6"
        title: root.rimStrengthTitle
        subtitle: root.rimStrengthSubtitle
        mode: MatusSliderRow.Mode.Title
        revealActive: root.revealActive
        minValue: 0
        maxValue: 200
        unit: "%"
        defaultValue: 100
        value: Math.round(root.rimStrength * 100)
        onSliderValueChanged: function (newValue) {
            root.rimStrengthModified(Math.round(newValue) / 100)
        }
        onResetClicked: root.rimStrengthModified(1.0)
    }

    // Liquid Glass rim colour swatch grid
    HubColorRoleGrid {
        Layout.fillWidth: true
        Layout.topMargin: root.cardTopMargin
        visible: root.showRimSection && root.rimEnabled
        tone: root.tone
        title: "Rim colour"
        roles: Theming.liquidGlassRimColorRoles
        activeRole: root.rimColor
        resolveColor: role => Theming.resolveLiquidGlassRimColor(role)
        onRoleSelected: function (role) {
            root.rimColorSelected(role)
        }
    }
}
