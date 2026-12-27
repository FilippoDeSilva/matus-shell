pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Rows
import qs.Components.Visual
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Hyprland.Components

HubPageBase {
    id: root

    readonly property var _s: MatusWindowsService.state ?? ({})
    readonly property string _tilingLayout: String(root._s.tilingLayout ?? "dwindle")
    readonly property string _animProfile: String(root._s.animationProfile ?? "m3-hybrid")
    readonly property bool _animationsEnabled: root._s.animationsEnabled ?? true
    readonly property bool _blurEnabled: root._s.blur?.enabled ?? true
    readonly property bool _shadowEnabled: root._s.shadow?.enabled ?? true

    readonly property var _layoutLabels: ({
            "dwindle": "Dwindle",
            "master": "Master",
            "scrolling": "Scrolling"
        })

    readonly property var _profileLabels: ({
            "m3-expressive": "M3 Expressive",
            "m3-hybrid": "M3 Hybrid",
            "m3-emphasized": "M3 Emphasized",
            "m3-standard": "M3 Standard",
            "simple": "Simple"
        })

    title: "Hyprland"

    Component.onCompleted: MatusWindowsService.refresh()

    // Status & error banners
    HyprlandStatusBanners {
        Layout.fillWidth: true
        Layout.bottomMargin: Math.round(10 * Theming.spacingMultiplier)
        tone: root.tone
    }

    // Hero live preview + quick summary strip
    ColumnLayout {
        Layout.fillWidth: true
        spacing: Math.round(10 * Theming.spacingMultiplier)

        HyprlandPreviewCard {
            id: previewCard

            Layout.fillWidth: true
            first: true
            last: true
            tone: root.tone
            windowState: root._s
        }

        // Quick-overview status strip
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * Theming.spacingMultiplier)

            SummaryChip {
                Layout.fillWidth: true
                iconName: "grid_view"
                label: "Layout"
                value: root._layoutLabels[root._tilingLayout] ?? root._tilingLayout
                onClicked: root.hubState.openSubPage("hyprland/tiling")
            }

            SummaryChip {
                Layout.fillWidth: true
                iconName: root._animationsEnabled ? "motion_photos_on" : "motion_photos_off"
                label: "Motion"
                value: root._animationsEnabled ? (root._profileLabels[root._animProfile] ?? root._animProfile) : "Off"
                onClicked: root.hubState.openSubPage("hyprland/animations")
            }

            SummaryChip {
                Layout.fillWidth: true
                iconName: "blur_on"
                label: "Effects"
                value: {
                    if (root._blurEnabled && root._shadowEnabled)
                        return "Blur & Shadow"
                    if (root._blurEnabled)
                        return "Blur"
                    if (root._shadowEnabled)
                        return "Shadow"
                    return "Minimal"
                }
                onClicked: root.hubState.openSubPage("hyprland/effects")
            }
        }
    }

    // Spacer between hero section and nav list
    Item {
        implicitHeight: Math.round(12 * Theming.spacingMultiplier)
    }

    // Motion & Layout Section
    HubSectionHeader {
        first: true
        text: "Motion & Layout"
    }

    HubNavRow {
        tone: root.tone
        iconName: "animation"
        title: "Animations & Motion"
        subtitle: "Animation curves, workspace transitions, motion blur, and wobble"
        onClicked: root.hubState.openSubPage("hyprland/animations")
    }

    HubNavRow {
        tone: root.tone
        iconName: "grid_view"
        title: "Tiling & Layouts"
        subtitle: "Dwindle, master, and scrolling layout rules"
        onClicked: root.hubState.openSubPage("hyprland/tiling")
    }

    // Appearance & Effects Section
    HubSectionHeader {
        first: false
        text: "Appearance & Effects"
    }

    HubNavRow {
        tone: root.tone
        iconName: "rounded_corner"
        title: "Gaps & Borders"
        subtitle: "Inner and outer gaps, window rounding, and border thickness"
        onClicked: root.hubState.openSubPage("hyprland/gaps-borders")
    }

    HubNavRow {
        tone: root.tone
        iconName: "blur_on"
        title: "Visual Effects"
        subtitle: "Window opacity, frosted blur, and drop shadows"
        onClicked: root.hubState.openSubPage("hyprland/effects")
    }

    component SummaryChip: Rectangle {
        id: chip

        property string iconName: ""
        property string label: ""
        property string value: ""

        signal clicked

        implicitHeight: Math.round(54 * Theming.paddingMultiplier)
        radius: Math.round(16 * Theming.radiusMultiplier)
        color: chipHover.hovered ? (root.tone ? root.tone.well : Theming.surfaceContainerHigh) : (root.tone ? root.tone.row : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency))

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(14 * Theming.paddingMultiplier)
            anchors.rightMargin: Math.round(14 * Theming.paddingMultiplier)
            spacing: Math.round(10 * Theming.spacingMultiplier)

            MatusIcon {
                text: chip.iconName
                color: root.tone ? root.tone.acc : Theming.primary
                font.pixelSize: Theming.iconSize
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Math.round(1 * Theming.spacingMultiplier)

                MatusText {
                    Layout.fillWidth: true
                    text: chip.label
                    size: Math.round(11 * Theming.fontMultiplier)
                    weight: MatusText.Weight.Medium
                    color: root.tone ? root.tone.onVariant : Theming.surfaceVariantOn
                    elide: Text.ElideRight
                }

                MatusText {
                    Layout.fillWidth: true
                    text: chip.value
                    size: Math.round(13 * Theming.fontMultiplier)
                    weight: MatusText.Weight.DemiBold
                    color: root.tone ? root.tone.on : Theming.surfaceOn
                    elide: Text.ElideRight
                }
            }
        }

        HoverHandler {
            id: chipHover

            cursorShape: Qt.PointingHandCursor
        }

        TapHandler {
            onTapped: {
                MatusSoundService.playUi("ui-click")
                chip.clicked()
            }
        }
    }
}
