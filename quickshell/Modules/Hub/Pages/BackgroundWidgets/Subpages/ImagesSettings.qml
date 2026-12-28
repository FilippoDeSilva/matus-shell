pragma ComponentBehavior: Bound

import "EntryList.js" as EntryList
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    readonly property var _shapeModel: MatusWidgetRegistry.imageShapes
    readonly property var _entries: MatusConfig.backgroundWidgets.customImage.images || []
    property int _idCounter: 0
    property string _focusedId: ""

    function _syncFocusedFromSelection() {
        var focused = EntryList.focusedItemId(MatusEditMode.selectedWidget, "customImage")
        if (focused !== "")
            root._focusedId = focused
    }

    function _entrySummary(entry): string {
        var size = entry.size !== undefined ? entry.size : 200
        var shape = entry.shape || "Rounded"
        return shape + " · " + size + " px"
    }

    function _isExpanded(id: string): bool {
        if (root._focusedId !== "")
            return root._focusedId === id
        return root._entries.length <= 1
    }

    function _toggleExpanded(id: string) {
        root._focusedId = root._focusedId === id ? "" : id
    }

    // Legacy shapes removed from the curated list stay selectable as-is instead of falling back to index 0
    function _shapeModelFor(shape) {
        var s = shape || "Rounded"
        for (var i = 0; i < root._shapeModel.length; i++) {
            if (root._shapeModel[i].value === s)
                return root._shapeModel
        }
        return root._shapeModel.concat([
            {
                "value": s,
                "text": s + " (legacy)"
            }
        ])
    }

    function _entryFileName(entry) {
        return EntryList.entryFileName(entry)
    }

    function _commitEntry(id, patch) {
        MatusConfig.backgroundWidgets.customImage.images = EntryList.commitEntry(MatusConfig.backgroundWidgets.customImage.images, id, patch)
    }

    function _addEntry(path, shape) {
        root._idCounter++
        var newId = EntryList.makeId(root._idCounter)
        MatusConfig.backgroundWidgets.customImage.images = EntryList.addEntry(MatusConfig.backgroundWidgets.customImage.images, newId, {
            path: path || "",
            size: 200,
            shape: shape || "Rounded",
            cornerRadius: 24,
            x: -1,
            y: -1
        })
        root._focusedId = newId
        MatusConfig.backgroundWidgets.customImage.enabled = true
        MatusLogger.log("Set", "Custom image added")
    }

    function _removeEntry(id) {
        var remaining = EntryList.removeEntry(MatusConfig.backgroundWidgets.customImage.images, id)
        MatusConfig.backgroundWidgets.customImage.images = remaining
        if (root._focusedId === id)
            root._focusedId = ""
        if (remaining.length === 0)
            MatusConfig.backgroundWidgets.customImage.enabled = false
        MatusLogger.log("Set", "Custom image removed")
    }

    function _browseFor(entry) {
        MatusYadService.pick({
            title: "Select Widget Image",
            fileFilter: "Images | *.png *.jpg *.jpeg *.webp *.avif *.bmp *.gif *.tiff *.tif",
            preview: true
        }, function (path) {
            if (path && path !== "") {
                if (entry)
                    root._commitEntry(entry.id, {
                        path: path
                    })
                else
                    root._addEntry(path)
                MatusLogger.log("Set", "Custom image path: " + path)
            }
        })
    }

    title: "Custom Images Settings"
    isSubPage: true

    Component.onCompleted: root._syncFocusedFromSelection()

    Connections {
        function onSelectedWidgetChanged() {
            root._syncFocusedFromSelection()
        }

        target: MatusEditMode
    }

    HubSectionHeader {
        first: true
        text: "Configuration"
    }

    MatusToggleRow {
        configKey: "backgroundWidgets.customImage.enabled"
        iconName: "visibility"
        title: "Custom images on desktop"
        subtitle: "Display pinned photos on your desktop wallpaper"
        active: MatusConfig.backgroundWidgets.customImage.enabled
        checked: MatusConfig.backgroundWidgets.customImage.enabled
    }

    MatusConnectedRow {
        visible: root._entries.length > 0
        interactive: false
        iconName: "add_photo_alternate"
        title: "Add pinned image"
        subtitle: "Pin a new photo to the desktop canvas"
        active: true

        rightChildren: [
            MatusButton {
                size: MatusButton.Size.S
                text: "Add Image"
                iconName: "add"
                showIcon: true
                onClicked: root._browseFor(null)
            }
        ]
    }

    HubSectionHeader {
        text: "Pinned Images (" + root._entries.length + ")"
    }

    // Empty state card
    HubEmptyStateCard {
        visible: root._entries.length === 0
        Layout.fillWidth: true
        iconName: "collections"
        title: "No images pinned to desktop"
        hint: "Browse for a photo to pin on your desktop, then drag it into place in edit mode"
        buttonText: "Add Image"
        onCtaClicked: root._browseFor(null)
    }
    // Dynamic image cards
    ColumnLayout {
        visible: root._entries.length > 0
        Layout.fillWidth: true
        spacing: Math.round(16 * Theming.spacingMultiplier)

        Repeater {
            model: ScriptModel {
                objectProp: "id"
                values: root._entries
            }

            delegate: ColumnLayout {
                id: entryCard

                required property var modelData
                required property int index

                readonly property bool _expanded: root._isExpanded(entryCard.modelData.id)

                Layout.fillWidth: true
                spacing: Math.round(2 * Theming.spacingMultiplier)

                // Shared collapsible header with shape-masked thumbnail preview
                EntryCardHeader {
                    id: entryHeader

                    first: true
                    last: !entryCard._expanded
                    title: root._entryFileName(entryCard.modelData)
                    subtitle: root._entrySummary(entryCard.modelData)
                    expanded: entryCard._expanded
                    onBrowseClicked: root._browseFor(entryCard.modelData)
                    onToggleExpanded: root._toggleExpanded(entryCard.modelData.id)
                    onRemoveClicked: root._removeEntry(entryCard.modelData.id)

                    ClippingRectangle {
                        anchors.fill: parent
                        visible: (entryCard.modelData.shape || "Rounded") === "Rounded"
                        radius: Theming.radiusSm
                        color: Theming.withAlpha(entryHeader.effTone ? entryHeader.effTone.well : Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                        Image {
                            anchors.fill: parent
                            source: (entryCard.modelData.path && entryCard.modelData.path !== "") ? (entryCard.modelData.path.startsWith("/") ? "file://" + entryCard.modelData.path : entryCard.modelData.path) : ""
                            fillMode: Image.PreserveAspectCrop
                            cache: false
                            sourceSize: Qt.size(96, 96)
                            visible: entryCard.modelData.path && entryCard.modelData.path !== ""
                        }

                        MatusIcon {
                            anchors.centerIn: parent
                            visible: !entryCard.modelData.path || entryCard.modelData.path === ""
                            text: "add_photo_alternate"
                            color: entryHeader.effTone ? entryHeader.effTone.acc : Theming.primary
                            font.pixelSize: Math.round(24 * Theming.fontMultiplier)
                        }
                    }

                    // Loader-gated like CustomImageWidget so Rounded _entries never allocate the shape mask
                    Loader {
                        anchors.fill: parent
                        active: (entryCard.modelData.shape || "Rounded") !== "Rounded"
                        visible: active

                        sourceComponent: Component {
                            ClippingMaterialShape {
                                anchors.fill: parent
                                shape: entryCard.modelData.shape
                                color: Theming.withAlpha(entryHeader.effTone ? entryHeader.effTone.well : Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                                Image {
                                    anchors.fill: parent
                                    source: (entryCard.modelData.path && entryCard.modelData.path !== "") ? (entryCard.modelData.path.startsWith("/") ? "file://" + entryCard.modelData.path : entryCard.modelData.path) : ""
                                    fillMode: Image.PreserveAspectCrop
                                    cache: false
                                    sourceSize: Qt.size(96, 96)
                                    visible: entryCard.modelData.path && entryCard.modelData.path !== ""
                                }

                                MatusIcon {
                                    anchors.centerIn: parent
                                    visible: !entryCard.modelData.path || entryCard.modelData.path === ""
                                    text: "add_photo_alternate"
                                    color: entryHeader.effTone ? entryHeader.effTone.acc : Theming.primary
                                    font.pixelSize: Math.round(24 * Theming.fontMultiplier)
                                }
                            }
                        }
                    }
                }

                // Shape picker grid
                HubShapePicker {
                    visible: entryCard._expanded
                    shapes: root._shapeModelFor(entryCard.modelData.shape)
                    currentValue: entryCard.modelData.shape || "Rounded"
                    onSelected: function (value) {
                        root._commitEntry(entryCard.modelData.id, {
                            shape: value
                        })
                    }
                }

                // Sizing slider
                MatusSliderRow {
                    id: sizeSlider

                    visible: entryCard._expanded
                    Layout.fillWidth: true
                    mode: MatusSliderRow.Mode.Title
                    title: "Image size"
                    iconName: "photo_size_select_large"
                    updateOnRelease: true
                    value: entryCard.modelData.size !== undefined ? entryCard.modelData.size : 200
                    minValue: 80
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
                        MatusLogger.log("Set", "Custom image size reset to 200px")
                    }
                }

                // Corner radius slider (when shape is Rounded)
                MatusSliderRow {
                    id: radiusSlider

                    visible: entryCard._expanded && (entryCard.modelData.shape || "Rounded") === "Rounded"
                    Layout.fillWidth: true
                    mode: MatusSliderRow.Mode.Title
                    title: "Corner radius"
                    iconName: "rounded_corner"
                    updateOnRelease: true
                    value: entryCard.modelData.cornerRadius !== undefined ? entryCard.modelData.cornerRadius : 24
                    minValue: 0
                    maxValue: 64
                    unit: " px"
                    defaultValue: 24
                    onSliderValueChanged: function (newVal) {
                        root._commitEntry(entryCard.modelData.id, {
                            cornerRadius: newVal
                        })
                    }
                    onResetClicked: {
                        root._commitEntry(entryCard.modelData.id, {
                            cornerRadius: 24
                        })
                        radiusSlider.value = Qt.binding(function () {
                            return entryCard.modelData.cornerRadius !== undefined ? entryCard.modelData.cornerRadius : 24
                        })
                        MatusLogger.log("Set", "Custom image corner radius reset to 24px")
                    }
                }

                // Scale slider
                MatusSliderRow {
                    id: scaleSlider

                    visible: entryCard._expanded
                    Layout.fillWidth: true
                    last: true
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
                        MatusLogger.log("Set", "Custom image scale reset to 100%")
                    }
                }
            }
        }
    }
}
