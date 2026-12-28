pragma ComponentBehavior: Bound

import QtQuick
import qs.Components.Visual

// Thin MatusLiquidGlass wrapper forwarding liquid* tokens from a BackgroundWidgetRoot.
MatusLiquidGlass {
    id: root

    required property BackgroundWidgetRoot widgetRoot
    property bool rimEnabled: true

    blur: root.widgetRoot.liquidBlur
    tintOpacity: root.widgetRoot.liquidTint
    bevel: root.widgetRoot.liquidBevel
    depth: root.widgetRoot.liquidDepth
    strength: root.widgetRoot.liquidStrength
    dispersion: root.widgetRoot.liquidDispersion
    bulge: root.widgetRoot.liquidBulge
    adapt: root.widgetRoot.liquidAdapt
    rimStrength: root.rimEnabled ? root.widgetRoot.liquidRim : 0
    rimColor: root.widgetRoot.liquidRimColor
    edgeLineStrength: root.widgetRoot.liquidEdgeLine
    edgeLightStrength: root.widgetRoot.liquidEdgeLight
    edgeLightColor: root.widgetRoot.liquidEdgeColor
    edgeLipStrength: root.widgetRoot.liquidEdgeLip
    edgeLipColor: root.widgetRoot.liquidEdgeLipColor
    edgeWidth: root.widgetRoot.liquidEdgeWidth
}
