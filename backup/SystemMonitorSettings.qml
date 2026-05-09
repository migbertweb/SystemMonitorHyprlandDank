import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.Widgets

PluginSettings {
    id: root
    // pluginId is auto-injected, do not declare it

    StyledText {
        width: parent.width
        text: "System Monitor Desktop"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    ToggleSetting {
        settingKey: "showCpu"
        label: "Show CPU Usage"
        description: "Display real-time CPU utilization"
        defaultValue: true
    }

    ToggleSetting {
        settingKey: "showMemory"
        label: "Show Memory Usage"
        description: "Display used RAM percentage"
        defaultValue: true
    }

    ToggleSetting {
        settingKey: "showNetwork"
        label: "Show Network Activity"
        description: "Display upload and download speeds"
        defaultValue: true
    }

    ToggleSetting {
        settingKey: "showDisk"
        label: "Show Disk Usage"
        description: "Display disk read/write activity"
        defaultValue: true
    }

    SliderSetting {
        settingKey: "transparency"
        label: "Widget Transparency"
        description: "Adjust background opacity"
        minimumValue: 0.1
        maximumValue: 1.0
        defaultValue: 0.8
    }

    SelectionSetting {
        settingKey: "colorMode"
        label: "Accent Color Mode"
        description: "Choose which theme color to use"
        options: [
            { "label": "Primary", "value": "primary" },
            { "label": "Secondary", "value": "secondary" },
            { "label": "Custom", "value": "custom" }
        ]
        defaultValue: "primary"
    }

    ColorSetting {
        settingKey: "customColor"
        label: "Custom Accent Color"
        description: "Color to use when custom mode is selected"
        defaultValue: "#ffffff"
        // Removed visibility constraint to avoid potential reference errors during activation
    }

    SelectionSetting {
        settingKey: "graphInterval"
        label: "Graph History"
        description: "Time range shown in graphs"
        options: [
            { "label": "1 Minute", "value": 60 },
            { "label": "5 Minutes", "value": 300 },
            { "label": "10 Minutes", "value": 600 }
        ]
        defaultValue: 60
    }
}