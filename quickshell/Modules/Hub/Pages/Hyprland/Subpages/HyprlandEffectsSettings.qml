pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Components.Visual
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Hyprland.Components

HubPageBase {
    id: root

    property bool _advancedBlurOpen: false

    readonly property bool _overrideActive: MatusWindowsService.overrideActive
    readonly property var _s: MatusWindowsService.state ?? ({})
    readonly property var _blur: root._s.blur ?? ({})
    readonly property var _shadow: root._s.shadow ?? ({})
    readonly property bool _opacitySingle: root._s.opacitySingleMode ?? false

    title: "Visual Effects"
    isSubPage: true

    Component.onCompleted: MatusWindowsService.refresh()

    // Status & error banners
    HyprlandStatusBanners {
        Layout.fillWidth: true
        Layout.bottomMargin: Math.round(10 * Theming.spacingMultiplier)
        tone: root.tone
    }

    // Opacity
    HubSectionHeader {
        first: true
        text: "Opacity"
    }

    ColumnLayout {
        enabled: root._overrideActive
        Layout.fillWidth: true
        spacing: Math.round(2 * Theming.spacingMultiplier)

        HyprlandToggleRow {
            Layout.fillWidth: true
            tone: root.tone
            first: true
            last: false
            iconName: "opacity"
            title: "Single opacity mode"
            subtitle: "Use one opacity value for both active and inactive windows"
            checked: root._opacitySingle
            onToggled: MatusWindowsService.patch({
                opacitySingleMode: !root._opacitySingle
            }, true)
        }

        HyprlandDecimalSliderRow {
            visible: root._opacitySingle
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: true
            iconName: "contrast"
            title: "Window opacity"
            subtitle: "Global opacity for all windows"
            minValue: 0.2
            maxValue: 1.0
            stepSize: 0.02
            decimals: 2
            value: Number(root._s.singleWindowOpacity ?? 0.92)
            isOverridden: MatusWindowsService.isOverridden("singleWindowOpacity")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    singleWindowOpacity: v
                }, false)
            onResetClicked: MatusWindowsService.resetField("singleWindowOpacity")
        }

        HyprlandDecimalSliderRow {
            visible: !root._opacitySingle
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: false
            iconName: "brightness_high"
            title: "Active opacity"
            subtitle: "Opacity of the focused window"
            minValue: 0.2
            maxValue: 1.0
            stepSize: 0.02
            decimals: 2
            value: Number(root._s.activeOpacity ?? 0.92)
            isOverridden: MatusWindowsService.isOverridden("activeOpacity")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    activeOpacity: v
                }, false)
            onResetClicked: MatusWindowsService.resetField("activeOpacity")
        }

        HyprlandDecimalSliderRow {
            visible: !root._opacitySingle
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: true
            iconName: "brightness_low"
            title: "Inactive opacity"
            subtitle: "Opacity of unfocused windows"
            minValue: 0.2
            maxValue: 1.0
            stepSize: 0.02
            decimals: 2
            value: Number(root._s.inactiveOpacity ?? 0.86)
            isOverridden: MatusWindowsService.isOverridden("inactiveOpacity")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    inactiveOpacity: v
                }, false)
            onResetClicked: MatusWindowsService.resetField("inactiveOpacity")
        }
    }

    // Blur
    HubSectionHeader {
        text: "Blur"
    }

    ColumnLayout {
        enabled: root._overrideActive
        Layout.fillWidth: true
        spacing: Math.round(2 * Theming.spacingMultiplier)

        HyprlandToggleRow {
            Layout.fillWidth: true
            tone: root.tone
            first: true
            last: !(root._blur.enabled ?? true)
            iconName: "blur_on"
            title: "Window blur"
            subtitle: "Apply frosted background blur behind translucent windows"
            checked: root._blur.enabled ?? true
            onToggled: MatusWindowsService.patch({
                blur: {
                    enabled: !(root._blur.enabled ?? true)
                }
            }, true)
        }

        HyprlandDecimalSliderRow {
            visible: root._blur.enabled ?? true
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: false
            iconName: "blur_circular"
            title: "Blur size"
            subtitle: "Radius of the blur kernel"
            minValue: 1
            maxValue: 20
            stepSize: 1
            decimals: 0
            unit: " px"
            value: Number(root._blur.size ?? 10)
            isOverridden: MatusWindowsService.isOverridden("blur.size")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    blur: {
                        size: Math.round(v)
                    }
                }, false)
            onResetClicked: MatusWindowsService.resetField("blur.size")
        }

        HyprlandDecimalSliderRow {
            visible: root._blur.enabled ?? true
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: false
            iconName: "layers"
            title: "Blur passes"
            subtitle: "Number of blur iterations (higher is smoother)"
            minValue: 1
            maxValue: 4
            stepSize: 1
            decimals: 0
            value: Number(root._blur.passes ?? 3)
            isOverridden: MatusWindowsService.isOverridden("blur.passes")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    blur: {
                        passes: Math.round(v)
                    }
                }, false)
            onResetClicked: MatusWindowsService.resetField("blur.passes")
        }

        // Collapsible Advanced Blur header
        MatusConnectedRow {
            visible: root._blur.enabled ?? true
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: !root._advancedBlurOpen
            iconName: "tune"
            title: "Advanced blur"
            subtitle: "X-ray, popups, noise, brightness, contrast, and vibrancy"
            active: root._advancedBlurOpen
            onClicked: root._advancedBlurOpen = !root._advancedBlurOpen

            rightChildren: [
                MatusIcon {
                    text: root._advancedBlurOpen ? "expand_less" : "expand_more"
                    color: root.tone.on
                    font.pixelSize: Theming.iconSize
                }
            ]
        }

        ColumnLayout {
            visible: (root._blur.enabled ?? true) && root._advancedBlurOpen
            Layout.fillWidth: true
            spacing: Math.round(2 * Theming.spacingMultiplier)

            HyprlandToggleRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "filter_none"
                title: "X-ray blur"
                subtitle: "Ignore other floating windows behind blur"
                checked: root._blur.xray ?? false
                onToggled: MatusWindowsService.patch({
                    blur: {
                        xray: !(root._blur.xray ?? false)
                    }
                }, true)
            }

            HyprlandToggleRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "workspaces"
                title: "Blur special workspaces"
                subtitle: "Blur the background behind special workspaces"
                checked: root._blur.special ?? false
                onToggled: MatusWindowsService.patch({
                    blur: {
                        special: !(root._blur.special ?? false)
                    }
                }, true)
            }

            HyprlandToggleRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "menu_open"
                title: "Blur popups"
                subtitle: "Blur context menus and dropdown popups"
                checked: root._blur.popups ?? true
                onToggled: MatusWindowsService.patch({
                    blur: {
                        popups: !(root._blur.popups ?? true)
                    }
                }, true)
            }

            HyprlandToggleRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "keyboard"
                title: "Blur input methods"
                subtitle: "Blur candidate overlays from IMEs"
                checked: root._blur.inputMethods ?? true
                onToggled: MatusWindowsService.patch({
                    blur: {
                        inputMethods: !(root._blur.inputMethods ?? true)
                    }
                }, true)
            }

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "grain"
                title: "Blur noise"
                subtitle: "Subtle film grain to prevent color banding"
                minValue: 0.0
                maxValue: 0.2
                stepSize: 0.005
                decimals: 4
                value: Number(root._blur.noise ?? 0.04)
                isOverridden: MatusWindowsService.isOverridden("blur.noise")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        blur: {
                            noise: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("blur.noise")
            }

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "brightness_6"
                title: "Blur brightness"
                subtitle: "Luminance multiplier applied to blurred surfaces"
                minValue: 0.0
                maxValue: 2.0
                stepSize: 0.02
                decimals: 3
                value: Number(root._blur.brightness ?? 1.0)
                isOverridden: MatusWindowsService.isOverridden("blur.brightness")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        blur: {
                            brightness: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("blur.brightness")
            }

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "contrast"
                title: "Blur contrast"
                subtitle: "Contrast modulation for blurred layers"
                minValue: 0.0
                maxValue: 2.0
                stepSize: 0.02
                decimals: 3
                value: Number(root._blur.contrast ?? 0.89)
                isOverridden: MatusWindowsService.isOverridden("blur.contrast")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        blur: {
                            contrast: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("blur.contrast")
            }

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "palette"
                title: "Vibrancy"
                subtitle: "Color saturation boost inside blurred areas"
                minValue: 0.0
                maxValue: 1.0
                stepSize: 0.02
                decimals: 3
                value: Number(root._blur.vibrancy ?? 0.2)
                isOverridden: MatusWindowsService.isOverridden("blur.vibrancy")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        blur: {
                            vibrancy: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("blur.vibrancy")
            }

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: true
                iconName: "tonality"
                title: "Vibrancy darkness"
                subtitle: "How strongly vibrant tints affect dark colors"
                minValue: 0.0
                maxValue: 1.0
                stepSize: 0.02
                decimals: 3
                value: Number(root._blur.vibrancyDarkness ?? 0.2)
                isOverridden: MatusWindowsService.isOverridden("blur.vibrancyDarkness")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        blur: {
                            vibrancyDarkness: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("blur.vibrancyDarkness")
            }
        }
    }

    // Shadows
    HubSectionHeader {
        text: "Shadows"
    }

    ColumnLayout {
        enabled: root._overrideActive
        Layout.fillWidth: true
        spacing: Math.round(2 * Theming.spacingMultiplier)

        HyprlandToggleRow {
            Layout.fillWidth: true
            tone: root.tone
            first: true
            last: !(root._shadow.enabled ?? true)
            iconName: "shadow"
            title: "Drop shadows"
            subtitle: "Render soft shadows behind windows"
            checked: root._shadow.enabled ?? true
            onToggled: MatusWindowsService.patch({
                shadow: {
                    enabled: !(root._shadow.enabled ?? true)
                }
            }, true)
        }

        HyprlandDecimalSliderRow {
            visible: root._shadow.enabled ?? true
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: false
            iconName: "blur_linear"
            title: "Shadow range"
            subtitle: "Spread distance of window drop shadows"
            minValue: 0
            maxValue: 48
            stepSize: 1
            decimals: 0
            unit: " px"
            value: Number(root._shadow.range ?? 25)
            isOverridden: MatusWindowsService.isOverridden("shadow.range")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    shadow: {
                        range: Math.round(v)
                    }
                }, false)
            onResetClicked: MatusWindowsService.resetField("shadow.range")
        }

        HyprlandDecimalSliderRow {
            visible: root._shadow.enabled ?? true
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: false
            iconName: "gradient"
            title: "Shadow falloff"
            subtitle: "Render power controlling shadow softness (1–4)"
            minValue: 1
            maxValue: 4
            stepSize: 1
            decimals: 0
            value: Number(root._shadow.renderPower ?? 4)
            isOverridden: MatusWindowsService.isOverridden("shadow.renderPower")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    shadow: {
                        renderPower: Math.round(v)
                    }
                }, false)
            onResetClicked: MatusWindowsService.resetField("shadow.renderPower")
        }

        MatusConnectedRect {
            visible: root._shadow.enabled ?? true
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: true
            implicitHeight: offsetCol.implicitHeight + Math.round(32 * Theming.paddingMultiplier)

            ColumnLayout {
                id: offsetCol

                anchors.fill: parent
                anchors.margins: Math.round(16 * Theming.paddingMultiplier)
                spacing: Math.round(10 * Theming.spacingMultiplier)

                HubOptionGrid {
                    Layout.fillWidth: true
                    tone: root.tone
                    iconName: "open_with"
                    title: "Shadow offset"
                    subtitle: "Horizontal and vertical shadow shift (px)"
                    columns: 5
                    tileHeight: Math.round(78 * Theming.paddingMultiplier)
                    currentValue: String(root._shadow.offset ?? "0 0")
                    model: [
                        {
                            value: "0 0",
                            label: "0 0",
                            icon: "filter_center_focus"
                        },
                        {
                            value: "0 2",
                            label: "0 2",
                            icon: "south"
                        },
                        {
                            value: "0 4",
                            label: "0 4",
                            icon: "arrow_downward"
                        },
                        {
                            value: "2 2",
                            label: "2 2",
                            icon: "south_east"
                        },
                        {
                            value: "4 4",
                            label: "4 4",
                            icon: "call_received"
                        }
                    ]
                    onSelected: value => MatusWindowsService.patch({
                            shadow: {
                                offset: value
                            }
                        }, true)
                }
            }
        }
    }
}
