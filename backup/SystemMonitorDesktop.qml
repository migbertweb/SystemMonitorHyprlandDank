import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Plugins

DesktopPluginComponent {
    id: root

    // Optional properties (as per documentation)
    defaultWidth: 320
    defaultHeight: 480
    minWidth: 240
    minHeight: 320

    // Reactivity via pluginData as per documented pattern
    readonly property bool showCpu: (pluginData?.showCpu) ?? true
    readonly property bool showMemory: (pluginData?.showMemory) ?? true
    readonly property bool showNetwork: (pluginData?.showNetwork) ?? true
    readonly property bool showDisk: (pluginData?.showDisk) ?? true
    readonly property real transparency: (pluginData?.transparency) ?? 0.8
    readonly property string colorMode: (pluginData?.colorMode) ?? "primary"
    readonly property color customColor: (pluginData?.customColor) ?? "#ffffff"
    readonly property int graphInterval: (pluginData?.graphInterval) ?? 60

    readonly property color accentColor: {
        switch (colorMode) {
        case "secondary":
            return Theme.secondary;
        case "custom":
            return customColor;
        default:
            return Theme.primary;
        }
    }

    readonly property color bgColor: Theme.withAlpha(Theme.surface, transparency)
    readonly property color tileBg: Theme.withAlpha(Theme.surfaceContainerHigh, transparency)
    readonly property color textColor: Theme.surfaceText
    readonly property color dimColor: Theme.surfaceVariantText

    // Monitoring logic state
    property var cpuHistory: []
    property var memHistory: []
    property var netRxHistory: []
    property var netTxHistory: []
    property var diskReadHistory: []
    property var diskWriteHistory: []
    readonly property int historySize: 60

    readonly property int sampleInterval: {
        switch (graphInterval) {
        case 60: return 1000;
        case 300: return 5000;
        case 600: return 10000;
        default: return 1000;
        }
    }

    readonly property var enabledTiles: {
        var tiles = [];
        if (showCpu) tiles.push("cpu");
        if (showMemory) tiles.push("mem");
        if (showNetwork) tiles.push("net");
        if (showDisk) tiles.push("disk");
        return tiles;
    }

    function formatBytes(bytes) {
        if (!bytes) return "0B";
        if (bytes < 1024) return bytes.toFixed(0) + "B";
        if (bytes < 1024 * 1024) return (bytes / 1024).toFixed(0) + "K";
        if (bytes < 1024 * 1024 * 1024) return (bytes / (1024 * 1024)).toFixed(1) + "M";
        return (bytes / (1024 * 1024 * 1024)).toFixed(1) + "G";
    }

    function addToHistory(arr, val) {
        var newArr = arr.slice();
        newArr.push(val);
        if (newArr.length > historySize) newArr.shift();
        return newArr;
    }

    function sampleData() {
        if (typeof DgopService === "undefined") return;
        cpuHistory = addToHistory(cpuHistory, DgopService.cpuUsage || 0);
        memHistory = addToHistory(memHistory, DgopService.memoryUsage || 0);
        netRxHistory = addToHistory(netRxHistory, DgopService.networkRxRate || 0);
        netTxHistory = addToHistory(netTxHistory, DgopService.networkTxRate || 0);
        diskReadHistory = addToHistory(diskReadHistory, DgopService.diskReadRate || 0);
        diskWriteHistory = addToHistory(diskWriteHistory, DgopService.diskWriteRate || 0);
    }

    Component.onCompleted: {
        if (typeof DgopService !== "undefined") {
            DgopService.addRef(["cpu", "memory", "network", "disk", "system"]);
        }
    }

    Component.onDestruction: {
        if (typeof DgopService !== "undefined") {
            DgopService.removeRef(["cpu", "memory", "network", "disk", "system"]);
        }
    }

    SystemClock {
        precision: SystemClock.Seconds
        onDateChanged: {
            var sec = date.getSeconds();
            var intervalSec = Math.max(1, (root.sampleInterval / 1000));
            if (sec % intervalSec === 0)
                root.sampleData();
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.cornerRadius
        color: root.bgColor
        clip: true

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.spacingM
            spacing: Theme.spacingM

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingS
                ColumnLayout {
                    spacing: 0
                    StyledText {
                        text: (typeof DgopService !== "undefined" ? DgopService.hostname : "") || "System Monitor"
                        font.pixelSize: Theme.fontSizeMedium
                        font.weight: Font.Bold
                        color: root.textColor
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    StyledText {
                        text: (typeof DgopService !== "undefined" ? DgopService.shortUptime : "") || "Up --"
                        font.pixelSize: Theme.fontSizeSmall
                        color: root.dimColor
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                columns: root.widgetWidth > 500 ? 2 : 1
                rowSpacing: Theme.spacingS
                columnSpacing: Theme.spacingS

                Repeater {
                    model: root.enabledTiles
                    Rectangle {
                        id: tile
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.cornerRadius - 4
                        color: root.tileBg
                        clip: true
                        readonly property string type: modelData

                        Canvas {
                            anchors.fill: parent
                            renderStrategy: Canvas.Cooperative
                            property var hist: {
                                switch (tile.type) {
                                case "cpu": return root.cpuHistory;
                                case "mem": return root.memHistory;
                                case "net": return root.netRxHistory;
                                case "disk": return root.diskReadHistory;
                                default: return [];
                                }
                            }
                            onHistChanged: requestPaint()
                            onPaint: {
                                var ctx = getContext("2d");
                                ctx.reset();
                                if (!hist || hist.length < 2) return;
                                var maxVal = 100;
                                if (tile.type === "net" || tile.type === "disk") {
                                    maxVal = 1;
                                    for (var k = 0; k < hist.length; k++) maxVal = Math.max(maxVal, hist[k]);
                                    if (maxVal < 1) maxVal = 1;
                                }
                                var c = root.accentColor;
                                var grad = ctx.createLinearGradient(0, 0, 0, height);
                                grad.addColorStop(0, Qt.rgba(c.r, c.g, c.b, 0.2));
                                grad.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0.05));
                                ctx.fillStyle = grad;
                                ctx.beginPath();
                                ctx.moveTo(0, height);
                                for (var i = 0; i < hist.length; i++) {
                                    var x = (width / (root.historySize - 1)) * i;
                                    var y = height - (hist[i] / maxVal) * height * 0.7;
                                    ctx.lineTo(x, y);
                                }
                                ctx.lineTo(width, height);
                                ctx.fill();
                                ctx.strokeStyle = Qt.rgba(c.r, c.g, c.b, 0.5);
                                ctx.lineWidth = 1.5;
                                ctx.beginPath();
                                for (var j = 0; j < hist.length; j++) {
                                    var px = (width / (root.historySize - 1)) * j;
                                    var py = height - (hist[j] / maxVal) * height * 0.7;
                                    j === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py);
                                }
                                ctx.stroke();
                            }
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Theme.spacingS
                            spacing: 0
                            StyledText {
                                text: tile.type.toUpperCase()
                                font.pixelSize: Theme.fontSizeSmall
                                font.weight: Font.Bold
                                color: root.accentColor
                            }
                            Item { Layout.fillHeight: true }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Theme.spacingXS
                                StyledText {
                                    text: {
                                        if (typeof DgopService === "undefined") return "--";
                                        switch (tile.type) {
                                        case "cpu": return (DgopService.cpuUsage || 0).toFixed(0) + "%";
                                        case "mem": return (DgopService.memoryUsage || 0).toFixed(0) + "%";
                                        case "net": return root.formatBytes(DgopService.networkRxRate) + "/s";
                                        case "disk": return root.formatBytes(DgopService.diskReadRate) + "/s";
                                        default: return "";
                                        }
                                    }
                                    font.pixelSize: Theme.fontSizeLarge
                                    font.weight: Font.Medium
                                    color: root.textColor
                                }
                                Item { Layout.fillWidth: true }
                                StyledText {
                                    visible: tile.type === "cpu" && (typeof DgopService !== "undefined" && DgopService.cpuTemperature > 0)
                                    text: (typeof DgopService !== "undefined" ? DgopService.cpuTemperature.toFixed(0) : "0") + "°"
                                    font.pixelSize: Theme.fontSizeSmall
                                    color: (typeof DgopService !== "undefined" && DgopService.cpuTemperature > 75) ? Theme.error : root.dimColor
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
