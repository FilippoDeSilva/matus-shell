pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Hyprland.Components

HubPageBase {
    id: root

    readonly property bool _overrideActive: MatusWindowsService.overrideActive
    readonly property var _s: MatusWindowsService.state ?? ({})

    title: "Gaps & Borders"
    isSubPage: true

    Component.onCompleted: MatusWindowsService.refresh()

    // Status & error banners
    HyprlandStatusBanners {
        Layout.fillWidth: true
        Layout.bottomMargin: Math.round(10 * Theming.spacingMultiplier)
        tone: root.tone
    }

    // Gaps
    HubSectionHeader {
        first: true
        text: "Gaps"
    }

    ColumnLayout {
        enabled: root._overrideActive
        Layout.fillWidth: true
        spacing: Math.round(2 * Theming.spacingMultiplier)

        HyprlandGapsIllustrator {
            Layout.fillWidth: true
            tone: root.tone
            first: true
            last: false
            gapsIn: Number(root._s.gapsIn ?? 5)
            gapsOut: Number(root._s.gapsOut ?? 15)
        }

        HyprlandDecimalSliderRow {
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: false
            iconName: "space_bar"
            title: "Inner gaps"
            subtitle: "Space between adjacent tiled windows"
            minValue: 0
            maxValue: 32
            stepSize: 1
            decimals: 0
            unit: " px"
            value: Number(root._s.gapsIn ?? 5)
            isOverridden: MatusWindowsService.isOverridden("gapsIn")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    gapsIn: Math.round(v)
                }, false)
            onResetClicked: MatusWindowsService.resetField("gapsIn")
        }

        HyprlandDecimalSliderRow {
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: false
            iconName: "border_outer"
            title: "Outer gaps"
            subtitle: "Space between windows and screen edges"
            minValue: 0
            maxValue: 48
            stepSize: 1
            decimals: 0
            unit: " px"
            value: Number(root._s.gapsOut ?? 15)
            isOverridden: MatusWindowsService.isOverridden("gapsOut")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    gapsOut: Math.round(v)
                }, false)
            onResetClicked: MatusWindowsService.resetField("gapsOut")
        }

        HyprlandDecimalSliderRow {
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: false
            iconName: "crop_free"
            title: "Single window outer gaps"
            subtitle: "Outer gap used when only one window is open"
            minValue: 0
            maxValue: 48
            stepSize: 1
            decimals: 0
            unit: " px"
            value: Number(root._s.singleWindowGapsOut ?? 30)
            isOverridden: MatusWindowsService.isOverridden("singleWindowGapsOut")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    singleWindowGapsOut: Math.round(v)
                }, false)
            onResetClicked: MatusWindowsService.resetField("singleWindowGapsOut")
        }

        HyprlandDecimalSliderRow {
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: true
            iconName: "view_carousel"
            title: "Workspace gaps"
            subtitle: "Extra space between sliding workspaces"
            minValue: 0
            maxValue: 100
            stepSize: 5
            decimals: 0
            unit: " px"
            value: Number(root._s.gapsWorkspaces ?? 20)
            isOverridden: MatusWindowsService.isOverridden("gapsWorkspaces")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    gapsWorkspaces: Math.round(v)
                }, false)
            onResetClicked: MatusWindowsService.resetField("gapsWorkspaces")
        }
    }

    // Corners & Borders
    HubSectionHeader {
        text: "Corners & Borders"
    }

    ColumnLayout {
        enabled: root._overrideActive
        Layout.fillWidth: true
        spacing: Math.round(2 * Theming.spacingMultiplier)

        HyprlandDecimalSliderRow {
            Layout.fillWidth: true
            tone: root.tone
            first: true
            last: false
            iconName: "rounded_corner"
            title: "Rounding"
            subtitle: "Corner radius of windows in pixels"
            minValue: 0
            maxValue: 32
            stepSize: 1
            decimals: 0
            unit: " px"
            value: Number(root._s.rounding ?? 18)
            isOverridden: MatusWindowsService.isOverridden("rounding")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    rounding: Math.round(v)
                }, false)
            onResetClicked: MatusWindowsService.resetField("rounding")
        }

        HyprlandDecimalSliderRow {
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: false
            iconName: "line_curve"
            title: "Rounding power"
            subtitle: "Curve smoothness (2.0 is circular, higher is squircle)"
            minValue: 1.0
            maxValue: 10.0
            stepSize: 0.25
            decimals: 2
            value: Number(root._s.roundingPower ?? 5.0)
            isOverridden: MatusWindowsService.isOverridden("roundingPower")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    roundingPower: v
                }, false)
            onResetClicked: MatusWindowsService.resetField("roundingPower")
        }

        HyprlandDecimalSliderRow {
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: true
            iconName: "border_style"
            title: "Border size"
            subtitle: "Window frame thickness in pixels"
            minValue: 0
            maxValue: 10
            stepSize: 1
            decimals: 0
            unit: " px"
            value: Number(root._s.borderSize ?? 0)
            isOverridden: MatusWindowsService.isOverridden("borderSize")
            onSliderValueChanged: v => MatusWindowsService.patch({
                    borderSize: Math.round(v)
                }, false)
            onResetClicked: MatusWindowsService.resetField("borderSize")
        }
    }
}
