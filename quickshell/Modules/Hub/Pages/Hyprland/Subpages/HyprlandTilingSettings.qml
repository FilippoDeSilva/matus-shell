pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Shapes
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.Hyprland.Components

HubPageBase {
    id: root

    readonly property bool _overrideActive: MatusWindowsService.overrideActive
    readonly property var _s: MatusWindowsService.state ?? ({})
    readonly property var _dwindle: root._s.dwindle ?? ({})
    readonly property var _master: root._s.master ?? ({})
    readonly property var _scrolling: root._s.scrolling ?? ({})
    readonly property string _tilingLayout: String(root._s.tilingLayout ?? "dwindle")

    readonly property var _layoutOptions: [
        {
            id: "dwindle",
            label: "Dwindle"
        },
        {
            id: "master",
            label: "Master"
        },
        {
            id: "scrolling",
            label: "Scrolling"
        }
    ]

    readonly property var _masterNewStatuses: ["master", "slave", "inherit"]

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

    title: "Tiling & Layouts"
    isSubPage: true

    Component.onCompleted: MatusWindowsService.refresh()

    // Status & error banners
    HyprlandStatusBanners {
        Layout.fillWidth: true
        Layout.bottomMargin: Math.round(10 * Theming.spacingMultiplier)
        tone: root.tone
    }

    // Tiling
    HubSectionHeader {
        first: true
        text: "Tiling"
    }

    ColumnLayout {
        enabled: root._overrideActive
        Layout.fillWidth: true
        spacing: Math.round(2 * Theming.spacingMultiplier)

        // Layout mode segmented control
        HubIllustratorCard {
            Layout.fillWidth: true
            tone: root.tone
            first: true
            last: false
            icon: "grid_view"
            shape: MaterialShape.Shape.Clover4Leaf
            title: "Tiling layout"
            subtitle: "Window placement strategy for new tiled windows"
            contentPadding: Math.round(16 * Theming.paddingMultiplier)

            MatusConnectedButton {
                Layout.fillWidth: true
                fillWidth: true
                tone: root.tone
                mode: MatusConnectedButton.Mode.TextOnly
                model: root._labelsOf(root._layoutOptions)
                currentIndex: root._indexById(root._layoutOptions, root._tilingLayout)
                onSelected: index => MatusWindowsService.patch({
                        tilingLayout: root._layoutOptions[index].id
                    }, true)
            }
        }

        // Dynamic next-window placement diagram
        HyprlandLayoutDiagram {
            Layout.fillWidth: true
            tone: root.tone
            first: false
            last: false
            tilingLayout: root._tilingLayout
            dwindle: root._dwindle
            master: root._master
            scrolling: root._scrolling
        }

        // Active layout settings: Dwindle
        ColumnLayout {
            visible: root._tilingLayout === "dwindle"
            Layout.fillWidth: true
            spacing: Math.round(2 * Theming.spacingMultiplier)

            HyprlandToggleRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "splitscreen"
                title: "Preserve split"
                subtitle: "Keep split direction when rearranging windows"
                checked: root._dwindle.preserveSplit ?? true
                onToggled: MatusWindowsService.patch({
                    dwindle: {
                        preserveSplit: !(root._dwindle.preserveSplit ?? true)
                    }
                }, true)
            }

            HyprlandToggleRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "auto_awesome_mosaic"
                title: "Smart split"
                subtitle: "Split based on pointer position inside the window"
                checked: root._dwindle.smartSplit ?? false
                onToggled: MatusWindowsService.patch({
                    dwindle: {
                        smartSplit: !(root._dwindle.smartSplit ?? false)
                    }
                }, true)
            }

            HyprlandToggleRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: true
                iconName: "aspect_ratio"
                title: "Smart resizing"
                subtitle: "Resize the nearest split edge when dragging borders"
                checked: root._dwindle.smartResizing ?? true
                onToggled: MatusWindowsService.patch({
                    dwindle: {
                        smartResizing: !(root._dwindle.smartResizing ?? true)
                    }
                }, true)
            }
        }

        // Active layout settings: Master
        ColumnLayout {
            visible: root._tilingLayout === "master"
            Layout.fillWidth: true
            spacing: Math.round(2 * Theming.spacingMultiplier)

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "view_sidebar"
                title: "Master factor"
                subtitle: "Proportion of screen width given to the master pane"
                minValue: 0.25
                maxValue: 0.85
                stepSize: 0.05
                decimals: 2
                value: Number(root._master.mfact ?? 0.5)
                isOverridden: MatusWindowsService.isOverridden("master.mfact")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        master: {
                            mfact: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("master.mfact")
            }

            MatusConnectedRect {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                implicitHeight: orientCol.implicitHeight + Math.round(32 * Theming.paddingMultiplier)

                ColumnLayout {
                    id: orientCol

                    anchors.fill: parent
                    anchors.margins: Math.round(16 * Theming.paddingMultiplier)
                    spacing: Math.round(10 * Theming.spacingMultiplier)

                    HubOptionGrid {
                        Layout.fillWidth: true
                        tone: root.tone
                        iconName: "pivot_table_chart"
                        title: "Orientation"
                        subtitle: "Where the master pane sits"
                        columns: 5
                        tileHeight: Math.round(78 * Theming.paddingMultiplier)
                        currentValue: String(root._master.orientation ?? "left")
                        model: [
                            {
                                value: "left",
                                label: "Left",
                                icon: "align_horizontal_left"
                            },
                            {
                                value: "right",
                                label: "Right",
                                icon: "align_horizontal_right"
                            },
                            {
                                value: "top",
                                label: "Top",
                                icon: "align_vertical_top"
                            },
                            {
                                value: "bottom",
                                label: "Bottom",
                                icon: "align_vertical_bottom"
                            },
                            {
                                value: "center",
                                label: "Center",
                                icon: "align_horizontal_center"
                            }
                        ]
                        onSelected: value => MatusWindowsService.patch({
                                master: {
                                    orientation: value
                                }
                            }, true)
                    }
                }
            }

            MatusConnectedRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: true
                interactive: false
                active: true
                iconName: "add_box"
                title: "New window status"
                subtitle: "Whether newly opened windows become master or join the stack"

                rightChildren: [
                    MatusConnectedButton {
                        tone: root.tone
                        mode: MatusConnectedButton.Mode.TextOnly
                        model: ["Master", "Slave", "Inherit"]
                        currentIndex: Math.max(0, root._masterNewStatuses.indexOf(String(root._master.newStatus ?? "slave")))
                        onSelected: index => MatusWindowsService.patch({
                                master: {
                                    newStatus: root._masterNewStatuses[index]
                                }
                            }, true)
                    }
                ]
            }
        }

        // Active layout settings: Scrolling
        ColumnLayout {
            visible: root._tilingLayout === "scrolling"
            Layout.fillWidth: true
            spacing: Math.round(2 * Theming.spacingMultiplier)

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "view_column"
                title: "Column width"
                subtitle: "Default fraction of monitor width per column"
                minValue: 0.2
                maxValue: 1.0
                stepSize: 0.05
                decimals: 2
                value: Number(root._scrolling.columnWidth ?? 0.9)
                isOverridden: MatusWindowsService.isOverridden("scrolling.columnWidth")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        scrolling: {
                            columnWidth: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("scrolling.columnWidth")
            }

            HyprlandToggleRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "fullscreen"
                title: "Fullscreen on single column"
                subtitle: "Expand a lone column to fill the monitor"
                checked: root._scrolling.fullscreenOnOneColumn ?? true
                onToggled: MatusWindowsService.patch({
                    scrolling: {
                        fullscreenOnOneColumn: !(root._scrolling.fullscreenOnOneColumn ?? true)
                    }
                }, true)
            }

            MatusConnectedRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                interactive: false
                active: true
                iconName: "center_focus_strong"
                title: "Focus fit method"
                subtitle: "How focused columns align inside the viewport"

                rightChildren: [
                    MatusConnectedButton {
                        tone: root.tone
                        mode: MatusConnectedButton.Mode.TextOnly
                        model: ["Center", "Fit"]
                        currentIndex: Math.max(0, Math.min(1, Math.round(root._scrolling.focusFitMethod ?? 0)))
                        onSelected: index => MatusWindowsService.patch({
                                scrolling: {
                                    focusFitMethod: index
                                }
                            }, true)
                    }
                ]
            }

            HyprlandToggleRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "my_location"
                title: "Follow focus"
                subtitle: "Automatically scroll to keep the focused column visible"
                checked: root._scrolling.followFocus ?? true
                onToggled: MatusWindowsService.patch({
                    scrolling: {
                        followFocus: !(root._scrolling.followFocus ?? true)
                    }
                }, true)
            }

            HyprlandDecimalSliderRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "straighten"
                title: "Follow minimum visible"
                subtitle: "Minimum visible ratio before the strip scrolls"
                minValue: 0.0
                maxValue: 1.0
                stepSize: 0.05
                decimals: 2
                value: Number(root._scrolling.followMinVisible ?? 0.0)
                isOverridden: MatusWindowsService.isOverridden("scrolling.followMinVisible")
                onSliderValueChanged: v => MatusWindowsService.patch({
                        scrolling: {
                            followMinVisible: v
                        }
                    }, false)
                onResetClicked: MatusWindowsService.resetField("scrolling.followMinVisible")
            }

            MatusTextInputRow {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: false
                iconName: "width"
                title: "Explicit column widths"
                subtitle: "Comma-separated preset widths cycled by resize actions"
                placeholderText: "0.35, 0.5, 0.65, 1.0"
                inputText: String(root._scrolling.explicitColumnWidths ?? "")
                isModified: MatusWindowsService.isOverridden("scrolling.explicitColumnWidths")
                commitOnFocusLoss: true
                onTextSubmitted: txt => MatusWindowsService.patch({
                        scrolling: {
                            explicitColumnWidths: txt
                        }
                    }, true)
                onResetClicked: MatusWindowsService.resetField("scrolling.explicitColumnWidths")
            }

            MatusConnectedRect {
                Layout.fillWidth: true
                tone: root.tone
                first: false
                last: true
                implicitHeight: dirCol.implicitHeight + Math.round(32 * Theming.paddingMultiplier)

                ColumnLayout {
                    id: dirCol

                    anchors.fill: parent
                    anchors.margins: Math.round(16 * Theming.paddingMultiplier)
                    spacing: Math.round(10 * Theming.spacingMultiplier)

                    HubOptionGrid {
                        Layout.fillWidth: true
                        tone: root.tone
                        iconName: "swap_horiz"
                        title: "Scroll direction"
                        subtitle: "Direction new columns append along the strip"
                        columns: 4
                        tileHeight: Math.round(78 * Theming.paddingMultiplier)
                        currentValue: String(root._scrolling.direction ?? "right")
                        model: [
                            {
                                value: "right",
                                label: "Right",
                                icon: "arrow_forward"
                            },
                            {
                                value: "left",
                                label: "Left",
                                icon: "arrow_back"
                            },
                            {
                                value: "down",
                                label: "Down",
                                icon: "arrow_downward"
                            },
                            {
                                value: "up",
                                label: "Up",
                                icon: "arrow_upward"
                            }
                        ]
                        onSelected: value => MatusWindowsService.patch({
                                scrolling: {
                                    direction: value
                                }
                            }, true)
                    }
                }
            }
        }
    }
}
