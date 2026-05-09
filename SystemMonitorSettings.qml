import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Common
import qs.Widgets
import qs.Modules.Plugins

PluginSettingsComponent {
    id: root

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theme.spacingM
        spacing: Theme.spacingM

        StyledText {
            text: "System Monitor Settings"
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.Bold
            color: Theme.surfaceText
        }

        RowLayout {
            spacing: Theme.spacingM
            Label { text: "Display Text:"; color: Theme.surfaceVariantText }
            TextField {
                text: root.pluginData.displayText ?? "System Monitor Documentation Test"
                onTextChanged: root.updateSetting("displayText", text)
                Layout.fillWidth: true
            }
        }

        RowLayout {
            spacing: Theme.spacingM
            Label { text: "Opacity:"; color: Theme.surfaceVariantText }
            Slider {
                from: 0
                to: 100
                value: root.pluginData.backgroundOpacity ?? 80
                onValueChanged: root.updateSetting("backgroundOpacity", value)
                Layout.fillWidth: true
            }
        }

        Item { Layout.fillHeight: true }
    }
}
