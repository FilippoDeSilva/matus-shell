pragma ComponentBehavior: Bound

import "EntryList.js" as EntryList
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Visual
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    property int _idCounter: 0
    property var _expandedMap: ({})

    readonly property var _entries: MatusConfig.backgroundWidgets.sticker.stickers || []

    function _entryFileName(entry) {
        return EntryList.entryFileName(entry)
    }

    function _entrySummary(entry): string {
        var parts = []
        var size = entry.size !== undefined ? entry.size : 200
        parts.push(size + " px")
        var op = Math.round((entry.opacity !== undefined ? entry.opacity : 1.0) * 100)
        if (op < 100)
            parts.push(op + "% opacity")
        var tilt = entry.tilt !== undefined ? entry.tilt : 0
        if (tilt !== 0)
            parts.push((tilt > 0 ? "+" : "") + tilt + "°")
        var glow = entry.outlineWidth !== undefined ? entry.outlineWidth : 0
        if (glow > 0)
            parts.push("Glow " + glow + " px")
        return parts.join(" · ")
    }

    function _isExpanded(id: string): bool {
        if (root._expandedMap[id] !== undefined)
            return root._expandedMap[id] === true
        return root._entries.length <= 1
    }

    function _toggleExpanded(id: string) {
        var next = Object.assign({}, root._expandedMap)
        next[id] = !root._isExpanded(id)
        root._expandedMap = next
    }

    function _commitEntry(id, patch) {
        MatusConfig.backgroundWidgets.sticker.stickers = EntryList.commitEntry(MatusConfig.backgroundWidgets.sticker.stickers, id, patch)
    }

    function _addEntry(path) {
        root._idCounter++
        var newId = EntryList.makeId(root._idCounter)
        MatusConfig.backgroundWidgets.sticker.stickers = EntryList.addEntry(MatusConfig.backgroundWidgets.sticker.stickers, newId, {
            path: path || "",
            size: 200,
            outlineWidth: 0,
            glowColor: "white",
            tilt: 0,
            opacity: 1.0,
            x: -1,
            y: -1
        })
        var next = Object.assign({}, root._expandedMap)
        next[newId] = true
        root._expandedMap = next
        MatusConfig.backgroundWidgets.sticker.enabled = true
        MatusLogger.log("Set", "Sticker added")
    }

    function _removeEntry(id) {
        var remaining = EntryList.removeEntry(MatusConfig.backgroundWidgets.sticker.stickers, id)
        MatusConfig.backgroundWidgets.sticker.stickers = remaining
        if (root._expandedMap[id] !== undefined) {
            var next = Object.assign({}, root._expandedMap)
            delete next[id]
            root._expandedMap = next
        }
        if (remaining.length === 0)
            MatusConfig.backgroundWidgets.sticker.enabled = false
        MatusLogger.log("Set", "Sticker removed")
    }

    function _browseFor(entry) {
        MatusYadService.pick({
            title: "Select Sticker Image",
            fileFilter: "Images | *.png *.svg *.webp *.gif",
            preview: true
        }, function (path) {
            if (path && path !== "") {
                if (entry)
                    root._commitEntry(entry.id, {
                        path: path
                    })
                else
                    root._addEntry(path)
                MatusLogger.log("Set", "Sticker path: " + path)
            }
        })
    }

    title: "Sticker Settings"
    isSubPage: true

    HubSectionHeader {
        first: true
        text: "Configuration"
    }

    MatusToggleRow {
        configKey: "backgroundWidgets.sticker.enabled"
        iconName: "visibility"
        title: "Stickers on desktop"
        subtitle: "Display stickers on your desktop wallpaper"
        active: MatusConfig.backgroundWidgets.sticker.enabled
        checked: MatusConfig.backgroundWidgets.sticker.enabled
    }

    MatusConnectedRow {
        visible: root._entries.length > 0
        interactive: false
        iconName: "auto_awesome"
        title: "Add sticker"
        subtitle: "Browse for a picture to pin as a desktop sticker"
        active: true

        rightChildren: [
            MatusButton {
                size: MatusButton.Size.S
                text: "Add Sticker"
                iconName: "add"
                showIcon: true
                onClicked: root._browseFor(null)
            }
        ]
    }

    HubSectionHeader {
        text: "Stickers (" + root._entries.length + ")"
    }

    // Empty state card
    HubEmptyStateCard {
        visible: root._entries.length === 0
        Layout.fillWidth: true
        iconName: "auto_awesome"
        title: "No stickers pinned to desktop"
        hint: "Browse for a picture to pin on your desktop, then drag it into place in edit mode"
        buttonText: "Add Sticker"
        onCtaClicked: root._browseFor(null)
    }

    // Dynamic sticker cards
    Repeater {
        model: ScriptModel {
            objectProp: "id"
            values: root._entries
        }

        delegate: ColumnLayout {
            id: entryCard

            required property var modelData
            required property int index

            readonly property int _outlineWidth: entryCard.modelData.outlineWidth !== undefined ? entryCard.modelData.outlineWidth : 0
            readonly property bool _hasGlow: entryCard._outlineWidth > 0
            readonly property real _tilt: entryCard.modelData.tilt !== undefined ? entryCard.modelData.tilt : 0
            readonly property real _opacity: entryCard.modelData.opacity !== undefined ? entryCard.modelData.opacity : 1.0
            readonly property bool _expanded: root._isExpanded(entryCard.modelData.id)

            Layout.fillWidth: true
            Layout.topMargin: entryCard.index > 0 ? Theming.spacingMd : 0
            spacing: Math.round(2 * Theming.spacingMultiplier)

            // Header segment: live preview thumbnail, filename/summary, browse, expand, delete
            MatusConnectedRect {
                id: entryHeader

                Layout.fillWidth: true
                first: true
                last: !entryCard._expanded
                implicitHeight: headerRow.implicitHeight + Math.round(24 * Theming.paddingMultiplier)

                RowLayout {
                    id: headerRow

                    anchors.fill: parent
                    anchors.margins: Math.round(12 * Theming.paddingMultiplier)
                    spacing: Theming.spacingMd

                    // Live sticker thumbnail preview
                    ClippingRectangle {
                        Layout.preferredWidth: Math.round(52 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(52 * Theming.paddingMultiplier)
                        radius: Theming.radiusSm
                        color: Theming.withAlpha(entryHeader.effTone ? entryHeader.effTone.well : Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                        Image {
                            id: thumbImg

                            anchors.fill: parent
                            anchors.margins: Math.round(6 * Theming.paddingMultiplier)
                            source: (entryCard.modelData.path && entryCard.modelData.path !== "") ? (entryCard.modelData.path.startsWith("/") ? "file://" + entryCard.modelData.path : entryCard.modelData.path) : ""
                            fillMode: Image.PreserveAspectFit
                            cache: false
                            sourceSize: Qt.size(96, 96)
                            visible: entryCard.modelData.path && entryCard.modelData.path !== ""
                            opacity: entryCard._opacity
                            rotation: entryCard._tilt

                            Behavior on rotation {
                                MatusAnim {
                                    type: MatusAnim.FastSpatial
                                }
                            }
                        }

                        MatusIcon {
                            anchors.centerIn: parent
                            visible: !entryCard.modelData.path || entryCard.modelData.path === ""
                            text: "auto_awesome"
                            color: entryHeader.effTone ? entryHeader.effTone.acc : Theming.primary
                            font.pixelSize: Math.round(24 * Theming.fontMultiplier)
                        }
                    }

                    // Filename and compact current-state summary
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root._entryFileName(entryCard.modelData)
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: entryHeader.effTone ? entryHeader.effTone.on : Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root._entrySummary(entryCard.modelData)
                            size: Theming.fontSizeSmaller
                            color: entryHeader.effTone ? entryHeader.effTone.onVariant : Theming.surfaceVariantOn
                            elide: Text.ElideRight
                        }
                    }

                    // Browse image button
                    MatusButton {
                        Layout.alignment: Qt.AlignVCenter
                        size: MatusButton.Size.S
                        text: "Browse"
                        iconName: "folder_open"
                        onClicked: root._browseFor(entryCard.modelData)
                    }

                    // Expand / collapse details button
                    MatusIconButton {
                        Layout.alignment: Qt.AlignVCenter
                        buttonSize: Theming.iconCircleSize
                        iconSize: Theming.iconSizeSm
                        iconName: entryCard._expanded ? "expand_less" : "expand_more"
                        bgColor: entryHeader.effTone ? entryHeader.effTone.bg : Theming.surfaceContainerHighest
                        iconColor: entryHeader.effTone ? entryHeader.effTone.on : Theming.surfaceOn
                        onClicked: root._toggleExpanded(entryCard.modelData.id)
                    }

                    // Delete button
                    MatusIconButton {
                        Layout.alignment: Qt.AlignVCenter
                        buttonSize: Theming.iconCircleSize
                        iconSize: Theming.iconSizeSm
                        iconName: "delete"
                        bgColor: entryHeader.effTone ? entryHeader.effTone.bg : Theming.surfaceContainerHighest
                        iconColor: entryHeader.effTone ? entryHeader.effTone.on : Theming.surfaceOn
                        hoverColor: Theming.errorContainer
                        hoverIconColor: Theming.errorContainerOn
                        onClicked: root._removeEntry(entryCard.modelData.id)
                    }
                }
            }

            // Size & Appearance controls
            MatusSliderRow {
                id: sizeSlider

                visible: entryCard._expanded
                Layout.fillWidth: true
                mode: MatusSliderRow.Mode.Title
                title: "Sticker size"
                iconName: "photo_size_select_large"
                updateOnRelease: true
                value: entryCard.modelData.size !== undefined ? entryCard.modelData.size : 200
                minValue: 60
                maxValue: 400
                unit: " px"
                defaultValue: 200
                onSliderValueChanged: function (newVal) {
                    root._commitEntry(entryCard.modelData.id, {
                        size: newVal
                    })
                }
                onResetClicked: {
                    root._commitEntry(entryCard.modelData.id, {
                        size: 200
                    })
                    sizeSlider.value = Qt.binding(function () {
                        return entryCard.modelData.size !== undefined ? entryCard.modelData.size : 200
                    })
                    MatusLogger.log("Set", "Sticker size reset to 200px")
                }
            }

            MatusSliderRow {
                id: scaleSlider

                visible: entryCard._expanded
                Layout.fillWidth: true
                mode: MatusSliderRow.Mode.Title
                title: "Scale"
                iconName: "aspect_ratio"
                updateOnRelease: true
                value: Math.round(((entryCard.modelData.scale !== undefined && entryCard.modelData.scale > 0) ? entryCard.modelData.scale : 1.0) * 100)
                minValue: 50
                maxValue: 200
                unit: "%"
                defaultValue: 100
                onSliderValueChanged: function (newVal) {
                    root._commitEntry(entryCard.modelData.id, {
                        scale: newVal / 100
                    })
                }
                onResetClicked: {
                    root._commitEntry(entryCard.modelData.id, {
                        scale: 1.0
                    })
                    scaleSlider.value = Qt.binding(function () {
                        return Math.round(((entryCard.modelData.scale !== undefined && entryCard.modelData.scale > 0) ? entryCard.modelData.scale : 1.0) * 100)
                    })
                    MatusLogger.log("Set", "Sticker scale reset to 100%")
                }
            }

            MatusSliderRow {
                id: opacitySlider

                visible: entryCard._expanded
                Layout.fillWidth: true
                mode: MatusSliderRow.Mode.Title
                title: "Opacity"
                iconName: "opacity"
                updateOnRelease: true
                value: Math.round(entryCard._opacity * 100)
                minValue: 20
                maxValue: 100
                unit: "%"
                defaultValue: 100
                onSliderValueChanged: function (newVal) {
                    root._commitEntry(entryCard.modelData.id, {
                        opacity: newVal / 100
                    })
                }
                onResetClicked: {
                    root._commitEntry(entryCard.modelData.id, {
                        opacity: 1.0
                    })
                    opacitySlider.value = Qt.binding(function () {
                        return Math.round(entryCard._opacity * 100)
                    })
                    MatusLogger.log("Set", "Sticker opacity reset to 100%")
                }
            }

            // Transform controls
            MatusSliderRow {
                id: tiltSlider

                visible: entryCard._expanded
                Layout.fillWidth: true
                mode: MatusSliderRow.Mode.Title
                title: "Tilt"
                iconName: "rotate_right"
                updateOnRelease: true
                value: Math.round(entryCard._tilt)
                minValue: -45
                maxValue: 45
                unit: "°"
                defaultValue: 0
                onSliderValueChanged: function (newVal) {
                    root._commitEntry(entryCard.modelData.id, {
                        tilt: newVal
                    })
                }
                onResetClicked: {
                    root._commitEntry(entryCard.modelData.id, {
                        tilt: 0
                    })
                    tiltSlider.value = Qt.binding(function () {
                        return Math.round(entryCard._tilt)
                    })
                    MatusLogger.log("Set", "Sticker tilt reset to 0°")
                }
            }

            // Outline glow controls (glow color hidden when outline width is 0)
            MatusSliderRow {
                id: glowWidthSlider

                visible: entryCard._expanded
                Layout.fillWidth: true
                last: !entryCard._hasGlow
                mode: MatusSliderRow.Mode.Title
                title: "Outline glow width"
                iconName: "contrast"
                updateOnRelease: true
                value: entryCard._outlineWidth
                minValue: 0
                maxValue: 24
                unit: " px"
                defaultValue: 0
                onSliderValueChanged: function (newVal) {
                    root._commitEntry(entryCard.modelData.id, {
                        outlineWidth: newVal
                    })
                }
                onResetClicked: {
                    root._commitEntry(entryCard.modelData.id, {
                        outlineWidth: 0
                    })
                    glowWidthSlider.value = Qt.binding(function () {
                        return entryCard._outlineWidth
                    })
                    MatusLogger.log("Set", "Sticker outline glow width reset to 0px")
                }
            }

            MatusConnectedRow {
                visible: entryCard._expanded && entryCard._hasGlow
                Layout.fillWidth: true
                last: true
                interactive: false
                iconName: "invert_colors"
                title: "Glow color"
                subtitle: "Color of the glow silhouette"
                active: true

                rightChildren: [
                    MatusConnectedButton {
                        mode: MatusConnectedButton.Mode.TextOnly
                        model: ["Black", "White", "Primary"]
                        currentIndex: entryCard.modelData.glowColor === "black" ? 0 : entryCard.modelData.glowColor === "primary" ? 2 : 1
                        onSelected: function (index) {
                            const color = index === 0 ? "black" : index === 2 ? "primary" : "white"
                            root._commitEntry(entryCard.modelData.id, {
                                glowColor: color
                            })
                            MatusLogger.log("Set", "Sticker glow color: " + color)
                        }
                    }
                ]
            }
        }
    }
}
