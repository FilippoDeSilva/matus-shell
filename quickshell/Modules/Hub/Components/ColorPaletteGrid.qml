pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Hub.Components

// Shared swatch-palette picker styled identically to HubColorRoleGrid
HubIllustratorCard {
    id: root

    property var model: []
    property int columns: 0
    property string currentKey: ""
    property string iconName: "palette"

    readonly property int effectiveColumns: columns > 0 ? columns : Math.max(1, model.length)

    signal picked(string value)

    Layout.fillWidth: true
    icon: root.iconName || "palette"

    GridLayout {
        Layout.fillWidth: true
        columns: root.effectiveColumns
        columnSpacing: Math.round(10 * Theming.spacingMultiplier)
        rowSpacing: Math.round(10 * Theming.spacingMultiplier)

        Repeater {
            model: root.model

            delegate: GridTile {
                id: swatchTile

                required property var modelData
                readonly property bool itemDisabled: modelData.disabled === true

                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(84 * Theming.paddingMultiplier)
                tone: root.effTone
                active: modelData.value === root.currentKey
                enabled: !swatchTile.itemDisabled
                clickEnabled: !swatchTile.itemDisabled
                opacity: swatchTile.itemDisabled ? Theming.opacityDisabled : 1.0
                onClicked: {
                    if (!swatchTile.itemDisabled)
                        root.picked(modelData.value)
                }

                Column {
                    anchors.centerIn: parent
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    MatusColorSwatch {
                        anchors.horizontalCenter: parent.horizontalCenter
                        colors: swatchTile.modelData.colors
                    }

                    MatusText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: swatchTile.modelData.text
                        size: Theming.fontSizeSmallest
                        weight: MatusText.Weight.Medium
                        color: swatchTile.active ? root.effTone.accOn : root.effTone.on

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
