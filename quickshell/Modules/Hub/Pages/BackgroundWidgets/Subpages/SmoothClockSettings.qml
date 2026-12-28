pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    readonly property var _alignModel: [
        {
            "text": "Left",
            "value": "left"
        },
        {
            "text": "Center",
            "value": "center"
        },
        {
            "text": "Right",
            "value": "right"
        }
    ]

    function _keyIndex(model, key) {
        for (let i = 0; i < model.length; i++) {
            if (model[i].value === key)
                return i
        }
        return 0
    }

    title: "Smooth Clock Settings"
    isSubPage: true

    HubSectionHeader {
        first: true
        text: "Smooth Clock"
    }

    MatusToggleRow {
        configKey: "backgroundWidgets.clock.smooth.enabled"
        iconName: "schedule"
        title: "Smooth clock"
        subtitle: "Lockscreen-style digital clock layout"
        active: MatusConfig.backgroundWidgets.clock.smooth.enabled
        checked: MatusConfig.backgroundWidgets.clock.smooth.enabled
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.smooth.enabled
        configKey: "backgroundWidgets.clock.smooth.showDateAndWeather"
        iconName: "calendar_today"
        title: "Date & weather"
        subtitle: "Show date and live weather information alongside time"
        active: MatusConfig.backgroundWidgets.clock.smooth.showDateAndWeather
        checked: MatusConfig.backgroundWidgets.clock.smooth.showDateAndWeather
    }

    HubSectionHeader {
        visible: MatusConfig.backgroundWidgets.clock.smooth.enabled
        text: "Appearance"
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.smooth.enabled
        interactive: false
        iconName: "format_align_left"
        title: "Alignment"
        subtitle: "Align the clock with date and weather following"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root._alignModel
                currentIndex: root._keyIndex(root._alignModel, MatusConfig.backgroundWidgets.clock.smooth.alignment)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.smooth.alignment = root._alignModel[index].value
                    MatusLogger.log("Set", "Smooth clock align: " + root._alignModel[index].value)
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.smooth.enabled
        configKey: "backgroundWidgets.clock.smooth.invertColors"
        iconName: "invert_colors"
        title: "Invert colors"
        subtitle: "Invert clock colors for better contrast on light wallpapers"
        active: MatusConfig.backgroundWidgets.clock.smooth.invertColors
        checked: MatusConfig.backgroundWidgets.clock.smooth.invertColors
    }
}
