pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Hyprland.Components

HubPageBase {
    id: root

    readonly property bool _overrideActive: MatusWindowsService.overrideActive
    readonly property var _s: MatusWindowsService.state ?? ({})
    readonly property var _motionBlur: root._s.motionBlur ?? ({})
    readonly property var _wobble: root._s.wobble ?? ({})
    readonly property string _animProfile: String(root._s.animationProfile ?? "m3-hybrid")
    readonly property string _wsStyle: String(root._s.workspaceStyle ?? "slide")

    readonly property var _wsStyles: [
        {
            id: "slide",
            label: "Slide"
        },
        {
            id: "slidevert",
            label: "Slide Vertical"
        },
        {
            id: "slidefade",
            label: "Slide Fade"
        },
        {
            id: "slidefadevert",
            label: "Slide Fade Vertical"
        }
    ]

    function _indexById(arr: var, id: string): int {
        for (let i = 0; i < arr.length; i++) {
            if (arr[i].id === id)
                return i
        }
        return 0
    }

    function _labelsOf(arr: var): var {
        const out = []
        for (let i = 0; i < arr.length; i++)
            out.push(arr[i].label)
        return out
    }

    title: "Animations & Motion"
    isSubPage: true

    Component.onCompleted: MatusWindowsService.refresh()

    // Status & error banners
    HyprlandStatusBanners {
        Layout.fillWidth: true
        Layout.bottomMargin: Math.round(10 * Theming.spacingMultiplier)
        tone: root.tone
    }

    // Live animation preview
    HyprlandPreviewCard {
        id: previewCard

        Layout.fillWidth: true
        first: true
        last: true
        tone: root.tone
        windowState: root._s
    }

    // Animations
    HubSectionHeader {
        text: "Animations"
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
            iconName: "motion_photos_on"
            title: "Animations"
            subtitle: "Enable Hyprland window and workspace animations"
            checked: root._s.animationsEnabled ?? true
            onToggled: MatusWindowsService.patch({
                animationsEnabled: !(root._s.animationsEnabled ?? true)
            }, true)
        }

        HyprlandAnimationPicker {
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: false
            currentProfile: root._animProfile
            onProfileSelected: profileId => {
                MatusWindowsService.patch({
                    animationProfile: profileId
                }, true)
                previewCard.play(profileId, "", "all")
            }
            onProfileHovered: profileId => previewCard.play(profileId, "", "all")
        }

        HubIllustratorCard {
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: true
            icon: "transition_slide"
            shape: MaterialShape.Shape.Cookie6Sided
            title: "Workspace transition"
            subtitle: "Style used when switching workspaces"
            contentPadding: Math.round(16 * Theming.paddingMultiplier)

            MatusConnectedButton {
                Layout.fillWidth: true
                fillWidth: true
                tone: root.tone
                mode: MatusConnectedButton.Mode.TextOnly
                model: root._labelsOf(root._wsStyles)
                currentIndex: root._indexById(root._wsStyles, root._wsStyle)
                onSelected: index => {
                    const styleId = root._wsStyles[index].id
                    MatusWindowsService.patch({
                        workspaceStyle: styleId
                    }, true)
                    previewCard.play("", styleId, "workspace")
                }
            }
        }
    }

    // Motion Blur
    HubSectionHeader {
        text: "Motion Blur"
    }

    ColumnLayout {
        enabled: root._overrideActive
        Layout.fillWidth: true
        spacing: Math.round(2 * Theming.spacingMultiplier)

        HyprlandToggleRow {
            Layout.fillWidth: true
            tone: root.tone
            first: true
            last: !(root._motionBlur.enabled ?? false)
            iconName: "motion_blur"
            title: "Motion blur"
            subtitle: "Blur fast-moving windows during animations"
            checked: root._motionBlur.enabled ?? false
            onToggled: MatusWindowsService.patch({
                motionBlur: {
                    enabled: !(root._motionBlur.enabled ?? false)
                }
            }, true)
        }

        HyprlandDecimalSliderRow {
            visible: root._motionBlur.enabled ?? false
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: true
            iconName: "shutter_speed"
            title: "Motion blur samples"
            subtitle: "Higher samples look smoother at a GPU cost"
            minValue: 2
            maxValue: 16
            stepSize: 1
            decimals: 0
            value: Number(root._motionBlur.samples ?? 7)
            isOverridden: MatusWindowsService.isOverridden("motionBlur.samples")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    motionBlur: {
                        samples: Math.round(v)
                    }
                }, false)
            onResetClicked: MatusWindowsService.resetField("motionBlur.samples")
        }
    }

    // Wobble
    HubSectionHeader {
        text: "Wobble"
    }

    ColumnLayout {
        enabled: root._overrideActive
        Layout.fillWidth: true
        spacing: Math.round(2 * Theming.spacingMultiplier)

        HyprlandToggleRow {
            Layout.fillWidth: true
            tone: root.tone
            first: true
            last: !(root._wobble.enabled ?? true)
            iconName: "waves"
            title: "Wobbly windows"
            subtitle: "Spring-mesh deformation when dragging windows"
            checked: root._wobble.enabled ?? true
            onToggled: MatusWindowsService.patch({
                wobble: {
                    enabled: !(root._wobble.enabled ?? true)
                }
            }, true)
        }

        ColumnLayout {
            visible: root._wobble.enabled ?? true
            Layout.fillWidth: true
            spacing: Math.round(2 * Theming.spacingMultiplier)

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "grid_4x4"
                title: "Mesh density"
                subtitle: "Subdivisions across the window mesh"
                minValue: 2
                maxValue: 16
                stepSize: 1
                decimals: 0
                value: Number(root._wobble.mesh ?? 12)
                isOverridden: MatusWindowsService.isOverridden("wobble.mesh")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        wobble: {
                            mesh: Math.round(v)
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("wobble.mesh")
            }

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "compress"
                title: "Stiffness"
                subtitle: "Spring tension pulling the window back into shape"
                minValue: 20
                maxValue: 500
                stepSize: 10
                decimals: 0
                value: Number(root._wobble.stiffness ?? 280.0)
                isOverridden: MatusWindowsService.isOverridden("wobble.stiffness")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        wobble: {
                            stiffness: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("wobble.stiffness")
            }

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "linear_scale"
                title: "Damping"
                subtitle: "Friction that settles the wobble over time"
                minValue: 2
                maxValue: 60
                stepSize: 1
                decimals: 0
                value: Number(root._wobble.damping ?? 20.0)
                isOverridden: MatusWindowsService.isOverridden("wobble.damping")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        wobble: {
                            damping: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("wobble.damping")
            }

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "weight"
                title: "Mass"
                subtitle: "Inertia felt when accelerating windows"
                minValue: 0.2
                maxValue: 5.0
                stepSize: 0.1
                decimals: 1
                value: Number(root._wobble.mass ?? 1.0)
                isOverridden: MatusWindowsService.isOverridden("wobble.mass")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        wobble: {
                            mass: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("wobble.mass")
            }

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "flare"
                title: "Intensity"
                subtitle: "Overall amplitude of wobble deformation"
                minValue: 0.0
                maxValue: 3.0
                stepSize: 0.05
                decimals: 2
                value: Number(root._wobble.intensity ?? 0.15)
                isOverridden: MatusWindowsService.isOverridden("wobble.intensity")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        wobble: {
                            intensity: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("wobble.intensity")
            }

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "tune"
                title: "Value epsilon"
                subtitle: "Position threshold to stop simulating wobble"
                minValue: 0.0
                maxValue: 1.0
                stepSize: 0.05
                decimals: 2
                value: Number(root._wobble.valueEpsilon ?? 0.2)
                isOverridden: MatusWindowsService.isOverridden("wobble.valueEpsilon")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        wobble: {
                            valueEpsilon: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("wobble.valueEpsilon")
            }

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: true
                iconName: "speed"
                title: "Velocity epsilon"
                subtitle: "Velocity threshold to settle wobble simulation"
                minValue: 0.0
                maxValue: 1.0
                stepSize: 0.05
                decimals: 2
                value: Number(root._wobble.velocityEpsilon ?? 0.2)
                isOverridden: MatusWindowsService.isOverridden("wobble.velocityEpsilon")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        wobble: {
                            velocityEpsilon: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("wobble.velocityEpsilon")
            }
        }
    }
}
