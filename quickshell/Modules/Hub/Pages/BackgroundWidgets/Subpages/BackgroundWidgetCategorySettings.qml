pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.BackgroundWidgets.Components as BWComponents

// Shared preview-card grid subpage for a single background widget category
HubPageBase {
    id: root

    readonly property string _category: root.hubState ? root.hubState.routeParam : ""

    isSubPage: true
    title: root._category

    BWComponents.BackgroundWidgetPreviewCatalog {
        id: previewCatalog
    }

    // Widget preview cards
    GridLayout {
        visible: root._category !== "Images"
        Layout.fillWidth: true
        columns: width > Math.round(620 * Theming.paddingMultiplier) ? 2 : 1
        columnSpacing: Math.round(10 * Theming.spacingMultiplier)
        rowSpacing: Math.round(10 * Theming.spacingMultiplier)

        Repeater {
            model: MatusWidgetRegistry.entriesForCategory(root._category)

            delegate: BWComponents.BackgroundWidgetCard {
                id: widgetCard

                required property var modelData

                readonly property bool _isSticker: widgetCard.modelData.id === "sticker"
                readonly property int _stickerCount: widgetCard._isSticker ? (MatusConfig.backgroundWidgets.sticker.stickers || []).length : 0

                entry: widgetCard.modelData
                catalog: previewCatalog
                tone: root.tone
                previewsLive: true
                showSettingsButton: true
                multiAdd: widgetCard._isSticker
                count: widgetCard._stickerCount
                subtitle: widgetCard._isSticker ? (widgetCard._stickerCount > 0 ? (widgetCard._stickerCount + " pinned") : "Tap to add") : ""
                onToggleRequested: {
                    if (widgetCard._isSticker)
                        MatusWidgetRegistry.addSticker()
                    else
                        MatusWidgetRegistry.toggle(widgetCard.modelData.id)
                }
                onSettingsRequested: root.hubState.openSubPage(widgetCard.modelData.settingsRoute)
            }
        }
    }

    // Material shapes: each card pins a new custom image in that shape
    GridLayout {
        visible: root._category === "Images"
        Layout.fillWidth: true
        columns: width > Math.round(620 * Theming.paddingMultiplier) ? 3 : 2
        columnSpacing: Math.round(10 * Theming.spacingMultiplier)
        rowSpacing: Math.round(10 * Theming.spacingMultiplier)

        Repeater {
            model: root._category === "Images" ? MatusWidgetRegistry.imageShapes : []

            delegate: BWComponents.BackgroundWidgetShapeCard {
                required property var modelData

                shapeValue: modelData.value
                shapeText: modelData.text
                count: MatusWidgetRegistry.shapeCount(modelData.value)
                catalog: previewCatalog
                tone: root.tone
                previewsLive: true
                onAddRequested: MatusWidgetRegistry.addShapeImage(shapeValue)
                onSettingsRequested: root.hubState.openSubPage("widgets/images")
            }
        }
    }
}
