pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Hub.Components

// Swatch option grid for M3 border and rim colour roles
HubIllustratorCard {
    id: root

    property var roles: []
    property string activeRole: ""
    property var resolveColor: null
    property int columns: 4

    signal roleSelected(string role)

    icon: "palette"
    subtitle: root.roles.find(item => item.role === root.activeRole)?.label ?? (root.roles.length > 0 ? root.roles[0].label : "")

    GridLayout {
        Layout.fillWidth: true
        columns: root.columns
        columnSpacing: Math.round(10 * Theming.spacingMultiplier)
        rowSpacing: Math.round(10 * Theming.spacingMultiplier)

        Repeater {
            model: root.roles

            delegate: GridTile {
                id: swatchTile

                required property var modelData

                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(84 * Theming.paddingMultiplier)
                tone: root.effTone
                active: root.activeRole === modelData.role
                onClicked: root.roleSelected(modelData.role)

                Column {
                    anchors.centerIn: parent
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    MatusColorSwatch {
                        anchors.horizontalCenter: parent.horizontalCenter
                        colors: [root.resolveColor ? root.resolveColor(swatchTile.modelData.role) : Theming.primary]
                    }

                    MatusText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: swatchTile.modelData.label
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
