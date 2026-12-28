pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Smooth clock widget
Item {
    id: root

    readonly property date now: clock.date
    readonly property bool is12Hour: MatusConfig.services.clock.format.toLowerCase().indexOf("ap") !== -1
    readonly property bool uppercaseMeridiem: MatusConfig.services.clock.format.indexOf("AP") !== -1
    readonly property string timeString: Qt.formatTime(now, MatusConfig.services.clock.format)
    readonly property string dateString: Qt.formatDate(now, "ddd, MMM d")
    readonly property bool hasWeather: MatusWeatherService.temperature !== ""
    readonly property bool showDateAndWeather: MatusConfig.backgroundWidgets.clock.smooth.showDateAndWeather
    readonly property string alignment: MatusConfig.backgroundWidgets.clock.smooth.alignment
    readonly property bool invertColors: MatusConfig.backgroundWidgets.clock.smooth.invertColors
    readonly property int _maxInfoWidth: 240
    readonly property color _textColor: Theming.rolePalette(root.invertColors).surfaceOn
    readonly property int _textAlignment: {
        if (root.alignment === "center")
            return Text.AlignHCenter
        if (root.alignment === "right")
            return Text.AlignRight
        return Text.AlignLeft
    }
    readonly property int _layoutAlignment: {
        if (root.alignment === "center")
            return Qt.AlignHCenter
        if (root.alignment === "right")
            return Qt.AlignRight
        return Qt.AlignLeft
    }

    implicitWidth: timeReference.implicitWidth + (root.showDateAndWeather ? contentLayout.spacing + root._maxInfoWidth : 0)
    implicitHeight: contentLayout.implicitHeight
    width: implicitWidth
    height: implicitHeight

    // Pre-entrance state — PopAnim.start() animates both to their final values
    opacity: 0.0
    scale: 0.9

    Component.onCompleted: Qt.callLater(popAnim.start)

    PopAnim {
        id: popAnim

        target: root
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    // Offscreen reference measuring the widest time string so the widget's
    // bounding box stays constant as digits tick
    MatusText {
        id: timeReference

        visible: false
        text: root.is12Hour ? (root.uppercaseMeridiem ? "00:00 PM" : "00:00 pm") : "00:00"
        size: 96
        axes: ({
                "wght": 700,
                "wdth": 100,
                "ROND": 100,
                "opsz": 144
            })
    }

    RowLayout {
        id: contentLayout

        x: {
            if (root.alignment === "center")
                return Math.round((root.width - contentLayout.implicitWidth) / 2)
            if (root.alignment === "right")
                return root.width - contentLayout.implicitWidth
            return 0
        }
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        // Large digital time digits
        MatusText {
            text: root.timeString
            color: root._textColor
            size: 96
            axes: ({
                    "wght": 700,
                    "wdth": 100,
                    "ROND": 100,
                    "opsz": 144
                })
            Layout.alignment: Qt.AlignVCenter
        }

        // Date and weather information column aligned tightly with each other
        ColumnLayout {
            visible: root.showDateAndWeather
            Layout.maximumWidth: root._maxInfoWidth
            Layout.alignment: Qt.AlignVCenter
            spacing: 4

            // Date (e.g. "Fri, Jun 6")
            MatusText {
                text: root.dateString
                color: root._textColor
                size: 22
                axes: ({
                        "wght": 600,
                        "wdth": 100,
                        "ROND": 100
                    })
                elide: Text.ElideRight
                maximumLineCount: 1
                horizontalAlignment: root._textAlignment
                Layout.maximumWidth: root._maxInfoWidth
                Layout.alignment: root._layoutAlignment
            }

            // Weather row: icon + temperature + description inline
            RowLayout {
                id: weatherRow

                visible: root.hasWeather
                spacing: Theming.spacingSm
                Layout.maximumWidth: root._maxInfoWidth
                Layout.alignment: root._layoutAlignment

                MatusIcon {
                    id: weatherIcon

                    text: MatusWeatherService.iconName !== "" ? MatusWeatherService.iconName : "wb_sunny"
                    fill: 1
                    color: root._textColor
                    font.pixelSize: 22
                    Layout.alignment: Qt.AlignVCenter
                }

                MatusText {
                    id: weatherTemp

                    text: MatusWeatherService.temperature
                    color: root._textColor
                    size: 22
                    axes: ({
                            "wght": 600,
                            "wdth": 100,
                            "ROND": 100
                        })
                    Layout.alignment: Qt.AlignVCenter
                }

                Rectangle {
                    id: weatherDot

                    visible: MatusWeatherService.description !== ""
                    Layout.preferredWidth: 6
                    Layout.preferredHeight: 6
                    radius: 6 / 2
                    color: root._textColor
                    Layout.alignment: Qt.AlignVCenter
                }

                // Cap width instead of fillWidth so the row shrinks to content and aligns with date
                MatusText {
                    visible: MatusWeatherService.description !== ""
                    text: MatusWeatherService.description
                    color: root._textColor
                    size: 22
                    axes: ({
                            "wght": 600,
                            "wdth": 100,
                            "ROND": 100
                        })
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    Layout.maximumWidth: Math.max(0, root._maxInfoWidth - weatherIcon.implicitWidth - weatherTemp.implicitWidth - weatherDot.Layout.preferredWidth - weatherRow.spacing * 3)
                    Layout.alignment: Qt.AlignVCenter
                }
            }
        }
    }
}
