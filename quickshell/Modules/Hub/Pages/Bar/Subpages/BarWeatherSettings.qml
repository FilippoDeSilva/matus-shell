import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    readonly property bool isVerticalBar: MatusConfig.bar.position === "left" || MatusConfig.bar.position === "right"

    title: "Weather"
    isSubPage: true

    MatusConnectedRow {
        interactive: false
        iconName: "style"
        title: "Style"
        active: true
        subtitle: MatusConfig.bar.widgets.weather.style === "simple" ? "Plain glyph • temperature, clock text styling" : "Primary icon pill + temperature"

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Material", "Simple"]
                currentIndex: MatusConfig.bar.widgets.weather.style === "simple" ? 1 : 0
                onSelected: function (index) {
                    const style = index === 1 ? "simple" : "material"
                    MatusConfig.bar.widgets.weather.style = style
                    MatusLogger.log("Set", "Weather style: " + style)
                }
            }
        ]
    }

    MatusConnectedRow {
        interactive: false
        iconName: isVerticalBar ? "swap_vert" : "swap_horiz"
        title: "Icon position"
        active: true
        subtitle: MatusConfig.bar.widgets.weather.iconSide === "right" ? (isVerticalBar ? "Icon at the bottom of the temperature" : "Icon on the right of the temperature") : (isVerticalBar ? "Icon at the top of the temperature" : "Icon on the left of the temperature")

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: isVerticalBar ? ["Top", "Bottom"] : ["Left", "Right"]
                currentIndex: MatusConfig.bar.widgets.weather.iconSide === "right" ? 1 : 0
                onSelected: function (index) {
                    const side = index === 1 ? "right" : "left"
                    MatusConfig.bar.widgets.weather.iconSide = side
                    MatusLogger.log("Set", "Weather icon side: " + side)
                }
            }
        ]
    }
}
