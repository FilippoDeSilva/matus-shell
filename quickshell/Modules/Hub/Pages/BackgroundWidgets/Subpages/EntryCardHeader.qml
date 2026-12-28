pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Visual

// Collapsible card header shared by custom image and sticker settings entries.
MatusConnectedRect {
    id: root

    property string title: ""
    property string subtitle: ""
    property bool expanded: false
    default property alias thumbnail: thumbSlot.data

    signal browseClicked
    signal toggleExpanded
    signal removeClicked

    Layout.fillWidth: true
    implicitHeight: headerRow.implicitHeight + Math.round(18 * Theming.paddingMultiplier)

    // Clicking the header outside the action buttons toggles expand/collapse
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggleExpanded()
    }

    RowLayout {
        id: headerRow

        anchors.fill: parent
        anchors.leftMargin: Math.round(12 * Theming.paddingMultiplier)
        anchors.rightMargin: Math.round(10 * Theming.paddingMultiplier)
        anchors.topMargin: Math.round(9 * Theming.paddingMultiplier)
        anchors.bottomMargin: Math.round(9 * Theming.paddingMultiplier)
        spacing: Math.round(10 * Theming.spacingMultiplier)

        // Thumbnail slot supplied by the caller
        Item {
            id: thumbSlot

            Layout.preferredWidth: Math.round(48 * Theming.paddingMultiplier)
            Layout.preferredHeight: Math.round(48 * Theming.paddingMultiplier)
        }

        // Title and compact summary subtitle
        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Math.round(1 * Theming.spacingMultiplier)

            MatusText {
                Layout.fillWidth: true
                text: root.title
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.Medium
                color: root.effTone ? root.effTone.on : Theming.surfaceOn
                elide: Text.ElideRight
            }

            MatusText {
                visible: root.subtitle !== ""
                Layout.fillWidth: true
                text: root.subtitle
                size: Theming.fontSizeSmaller
                color: root.effTone ? root.effTone.onVariant : Theming.surfaceVariantOn
                elide: Text.ElideRight
            }
        }

        // Compact action buttons
        RowLayout {
            Layout.alignment: Qt.AlignVCenter
            spacing: Math.round(6 * Theming.spacingMultiplier)

            MatusButton {
                size: MatusButton.Size.S
                text: "Browse"
                iconName: "folder_open"
                onClicked: root.browseClicked()
            }

            MatusIconButton {
                buttonSize: Theming.iconCircleSize
                iconSize: Theming.iconSizeSm
                iconName: root.expanded ? "expand_less" : "expand_more"
                bgColor: Theming.primaryContainer
                iconColor: Theming.primaryContainerOn
                onClicked: root.toggleExpanded()
            }

            MatusIconButton {
                buttonSize: Theming.iconCircleSize
                iconSize: Theming.iconSizeSm
                iconName: "delete"
                bgColor: Theming.primaryContainer
                iconColor: Theming.primaryContainerOn
                hoverColor: Theming.errorContainer
                hoverIconColor: Theming.errorContainerOn
                onClicked: root.removeClicked()
            }
        }
    }
}
