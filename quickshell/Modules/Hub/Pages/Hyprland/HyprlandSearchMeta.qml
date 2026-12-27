pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

Singleton {
    id: root

    // Search metadata for the Hyprland chapter — colocated with the pages it describes.
    readonly property var entries: [
        {
            route: "hyprland",
            section: "HYPRLAND",
            title: "Hyprland",
            subtitle: "Animations, tiling layouts, gaps, borders, blur, and window effects",
            keywords: "hyprland compositor window manager appearance overrides",
            controlType: "nav",
            iconName: "window"
        },
        {
            route: "hyprland/animations",
            section: "HYPRLAND",
            title: "Animations & Motion",
            subtitle: "Animation curves, workspace transitions, motion blur, and wobble",
            keywords: "hyprland animations profile expressive hybrid emphasized standard simple workspace transition slide fade motion blur wobble spring mesh",
            controlType: "nav",
            iconName: "animation"
        },
        {
            route: "hyprland/tiling",
            section: "HYPRLAND",
            title: "Tiling & Layouts",
            subtitle: "Dwindle, master, and scrolling layout rules",
            keywords: "hyprland tiling layout dwindle master scrolling split mfact orientation column width direction",
            controlType: "nav",
            iconName: "grid_view"
        },
        {
            route: "hyprland/gaps-borders",
            section: "HYPRLAND",
            title: "Gaps & Borders",
            subtitle: "Inner and outer gaps, window rounding, and border thickness",
            keywords: "hyprland gaps inner outer workspace rounding corner power squircle border size thickness",
            controlType: "nav",
            iconName: "rounded_corner"
        },
        {
            route: "hyprland/effects",
            section: "HYPRLAND",
            title: "Visual Effects",
            subtitle: "Window opacity, frosted blur, and drop shadows",
            keywords: "hyprland opacity active inactive blur size passes xray popups noise vibrancy shadow range falloff offset",
            controlType: "nav",
            iconName: "blur_on"
        }
    ]
}
