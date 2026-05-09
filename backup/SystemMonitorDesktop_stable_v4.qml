import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.Modules.Plugins

DesktopPluginComponent {
    id: root
    
    minWidth: 180
    minHeight: 400 

    property real bgOpacity: (pluginData.backgroundOpacity ?? 80) / 100

    // --- LÓGICA DE HISTORIALES ---
    property var cpuHistory: []
    property var ramHistory: []
    property var diskReadHistory: []
    property var diskWriteHistory: []
    readonly property int historySize: 60

    function updateHistories() {
        if (typeof DgopService !== "undefined") {
            // CPU
            var cHistory = cpuHistory.slice();
            cHistory.push(DgopService.cpuUsage || 0);
            if (cHistory.length > historySize) cHistory.shift();
            cpuHistory = cHistory;

            // RAM
            var rHistory = ramHistory.slice();
            rHistory.push(DgopService.memoryUsage || 0);
            if (rHistory.length > historySize) rHistory.shift();
            ramHistory = rHistory;

            // Disk I/O
            var drHistory = diskReadHistory.slice();
            drHistory.push(DgopService.diskReadRate || 0);
            if (drHistory.length > historySize) drHistory.shift();
            diskReadHistory = drHistory;

            var dwHistory = diskWriteHistory.slice();
            dwHistory.push(DgopService.diskWriteRate || 0);
            if (dwHistory.length > historySize) dwHistory.shift();
            diskWriteHistory = dwHistory;
        }
    }

    function formatGB(kb) {
        if (!kb || kb < 0) return "0.0G";
        return (kb / (1024 * 1024)).toFixed(1) + "G";
    }

    function formatRate(bytes) {
        if (!bytes || bytes < 0) return "0B/s";
        if (bytes < 1024) return bytes.toFixed(0) + "B/s";
        if (bytes < 1048576) return (bytes / 1024).toFixed(1) + "K/s";
        return (bytes / 1048576).toFixed(1) + "M/s";
    }

    // Parsea "45%" a 0.45
    function getPercentValue(percentStr) {
        if (!percentStr) return 0;
        return (parseFloat(percentStr.replace("%", "")) || 0) / 100;
    }

    SystemClock {
        precision: SystemClock.Seconds
        onDateChanged: { root.updateHistories(); }
    }

    Component.onCompleted: {
        if (typeof DgopService !== "undefined") {
            DgopService.addRef(["system", "cpu", "memory", "disk", "diskmounts"]);
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.cornerRadius
        color: Theme.withAlpha(Theme.surfaceContainer, root.bgOpacity)
        border.color: Theme.withAlpha(Theme.outline, 0.15)
        border.width: 1

        Column {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            // --- ENCABEZADO (CENTRADO) ---
            Column {
                id: headerArea
                width: parent.width
                spacing: 2
                Text {
                    width: parent.width
                    text: (typeof DgopService !== "undefined" ? DgopService.hostname : "SYSTEM MONITOR")
                    color: Theme.primary
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.Bold
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: (typeof DgopService !== "undefined") 
                          ? DgopService.kernelVersion + " (" + DgopService.architecture + ")"
                          : "Linux --"
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall - 3
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: "Uptime: " + (typeof DgopService !== "undefined" ? DgopService.shortUptime : "--")
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall - 3
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            // --- SECCIÓN CPU ---
            Item {
                id: cpuSection
                width: parent.width
                height: Math.max(70, (parent.height * 0.18))
                Text {
                    id: cpuLabel; text: "CPU"; color: Theme.primary
                    font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold
                    anchors.left: parent.left; anchors.top: parent.top
                }
                Text {
                    id: cpuModelTxt; text: (typeof DgopService !== "undefined" ? DgopService.cpuModel : "--")
                    color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 4; font.italic: true
                    anchors.left: cpuLabel.right; anchors.leftMargin: 6; anchors.verticalCenter: cpuLabel.verticalCenter
                    width: parent.width - cpuLabel.width - tempTxt.width - 20; elide: Text.ElideRight
                }
                Text {
                    id: tempTxt; property real temp: (typeof DgopService !== "undefined") ? DgopService.cpuTemperature : 0
                    text: temp > 0 ? temp.toFixed(0) + "°C" : "--°C"
                    color: temp > 80 ? Theme.error : (temp > 65 ? Theme.warning : Theme.surfaceVariantText)
                    font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold
                    anchors.right: parent.right; anchors.top: parent.top
                }
                Text {
                    id: cpuPercent; text: (typeof DgopService !== "undefined" ? Math.round(DgopService.cpuUsage) : 0) + "%"
                    color: Theme.surfaceText; font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.Medium; font.family: "Monospace"
                    anchors.left: parent.left; anchors.top: cpuLabel.bottom; anchors.topMargin: -2
                }
                Canvas {
                    id: cpuCanvas; anchors.fill: parent; anchors.topMargin: 20; anchors.bottomMargin: 15; z: -1
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset();
                        if (root.cpuHistory.length < 2) return;
                        var w = width, h = height, step = w / (root.historySize - 1);
                        ctx.beginPath(); ctx.lineWidth = 1.2; ctx.strokeStyle = Theme.primary;
                        for (var i = 0; i < root.cpuHistory.length; i++) {
                            var x = i * step, y = h - (root.cpuHistory[i] / 100 * h);
                            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                        }
                        ctx.stroke();
                        ctx.lineTo(root.cpuHistory.length * step, h); ctx.lineTo(0, h); ctx.closePath();
                        ctx.fillStyle = Theme.withAlpha(Theme.primary, 0.08); ctx.fill();
                    }
                    Connections { target: root; function onCpuHistoryChanged() { cpuCanvas.requestPaint(); } }
                }
                Rectangle {
                    anchors.bottom: cpuDetails.top; anchors.bottomMargin: 2
                    width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1)
                    Rectangle {
                        width: parent.width * (typeof DgopService !== "undefined" ? Math.min(100, DgopService.cpuUsage) / 100 : 0)
                        height: parent.height; color: Theme.primary
                    }
                }
                Text {
                    id: cpuDetails; anchors.bottom: parent.bottom; anchors.left: parent.left; width: parent.width
                    text: (typeof DgopService !== "undefined") ? (DgopService.cpuFrequency ? (DgopService.cpuFrequency / 1000).toFixed(2) + "GHz " : "") + (DgopService.cpuGovernor ? "| " + DgopService.cpuGovernor : "") : "--"
                    color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; elide: Text.ElideRight
                }
            }

            // --- SECCIÓN RAM ---
            Item {
                id: ramSection
                width: parent.width
                height: Math.max(60, (parent.height * 0.18))
                Text {
                    id: ramLabel; text: "RAM"; color: Theme.secondary
                    font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold
                    anchors.left: parent.left; anchors.top: parent.top
                }
                Text {
                    text: (typeof DgopService !== "undefined") ? formatGB(DgopService.usedMemoryKB) + " / " + formatGB(DgopService.totalMemoryKB) : "-- / --"
                    color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 2
                    font.weight: Font.Medium; anchors.right: parent.right; anchors.top: parent.top
                }
                Text {
                    id: ramPercent; text: (typeof DgopService !== "undefined" ? Math.round(DgopService.memoryUsage) : 0) + "%"
                    color: Theme.surfaceText; font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.Medium; font.family: "Monospace"
                    anchors.left: parent.left; anchors.top: ramLabel.bottom; anchors.topMargin: -2
                }
                Canvas {
                    id: ramCanvas; anchors.fill: parent; anchors.topMargin: 18; anchors.bottomMargin: 10; z: -1
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset();
                        if (root.ramHistory.length < 2) return;
                        var w = width, h = height, step = w / (root.historySize - 1);
                        ctx.beginPath(); ctx.lineWidth = 1.2; ctx.strokeStyle = Theme.secondary;
                        for (var i = 0; i < root.ramHistory.length; i++) {
                            var x = i * step, y = h - (root.ramHistory[i] / 100 * h);
                            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                        }
                        ctx.stroke();
                        ctx.lineTo(root.ramHistory.length * step, h); ctx.lineTo(0, h); ctx.closePath();
                        ctx.fillStyle = Theme.withAlpha(Theme.secondary, 0.08); ctx.fill();
                    }
                    Connections { target: root; function onRamHistoryChanged() { ramCanvas.requestPaint(); } }
                }
                Rectangle {
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 2
                    width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1)
                    Rectangle {
                        width: parent.width * (typeof DgopService !== "undefined" ? Math.min(100, DgopService.memoryUsage) / 100 : 0)
                        height: parent.height; color: Theme.secondary
                    }
                }
            }

            // --- SECCIÓN zRAM (SWAP) ---
            Item {
                id: zramSection
                width: parent.width
                height: Math.max(35, (parent.height * 0.10))
                Text {
                    id: zramLabel; text: "zRAM"; color: Theme.surfaceText
                    font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold
                    anchors.left: parent.left; anchors.top: parent.top
                }
                Text {
                    text: (typeof DgopService !== "undefined" && DgopService.totalSwapKB > 0) ? formatGB(DgopService.usedSwapKB) + " / " + formatGB(DgopService.totalSwapKB) : "0.0G / 0.0G"
                    color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 2
                    font.weight: Font.Medium; anchors.right: parent.right; anchors.top: parent.top
                }
                Text {
                    id: zramPercent; 
                    readonly property real zUsage: (typeof DgopService !== "undefined" && DgopService.totalSwapKB > 0) ? (DgopService.usedSwapKB / DgopService.totalSwapKB) * 100 : 0
                    text: Math.round(zUsage) + "%"
                    color: Theme.surfaceText; font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.Medium; font.family: "Monospace"
                    anchors.left: parent.left; anchors.top: zramLabel.bottom; anchors.topMargin: -4
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1)
                    Rectangle {
                        property real zUsage: (typeof DgopService !== "undefined" && DgopService.totalSwapKB > 0) ? (DgopService.usedSwapKB / DgopService.totalSwapKB) * 100 : 0
                        width: parent.width * (Math.min(100, zUsage) / 100)
                        height: parent.height; color: Theme.tertiary
                    }
                }
            }

            // --- SECCIÓN DISK I/O ---
            Item {
                id: diskSection
                width: parent.width
                height: Math.max(85, (parent.height * 0.20))

                Text {
                    id: diskLabel; text: "DISK I/O"; color: Theme.warning
                    font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold
                    anchors.left: parent.left; anchors.top: parent.top
                }

                Text {
                    id: diskRates
                    text: "R: " + formatRate(typeof DgopService !== "undefined" ? DgopService.diskReadRate : 0) + 
                          " | W: " + formatRate(typeof DgopService !== "undefined" ? DgopService.diskWriteRate : 0)
                    color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3
                    anchors.right: parent.right; anchors.top: parent.top
                }

                Canvas {
                    id: diskCanvas; anchors.fill: parent; anchors.topMargin: 20; anchors.bottomMargin: 40; z: -1
                    onPaint: {
                        var ctx = getContext("2d"); ctx.reset();
                        if (root.diskReadHistory.length < 2) return;
                        var w = width, h = height, step = w / (root.historySize - 1);
                        var maxRate = 1048576; 
                        for (var k=0; k<root.diskReadHistory.length; k++) {
                            maxRate = Math.max(maxRate, root.diskReadHistory[k], root.diskWriteHistory[k]);
                        }
                        ctx.beginPath(); ctx.lineWidth = 1.2; ctx.strokeStyle = Theme.warning;
                        for (var i = 0; i < root.diskReadHistory.length; i++) {
                            var x = i * step, y = h - (root.diskReadHistory[i] / maxRate * h);
                            if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                        }
                        ctx.stroke();
                        ctx.lineTo(root.diskReadHistory.length * step, h); ctx.lineTo(0, h); ctx.closePath();
                        ctx.fillStyle = Theme.withAlpha(Theme.warning, 0.08); ctx.fill();
                    }
                    Connections { target: root; function onDiskReadHistoryChanged() { diskCanvas.requestPaint(); } }
                }

                // Información Detallada de Discos (Lógica Segura)
                Column {
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 4
                    width: parent.width; spacing: 4
                    
                    Repeater {
                        model: (typeof DgopService !== "undefined" && DgopService.diskMounts) ? DgopService.diskMounts.filter(m => m.mount === "/" || m.mount === "/home") : []
                        delegate: Column {
                            width: parent.width; spacing: 1
                            Row {
                                width: parent.width
                                Text { 
                                    text: (modelData.mount || "--") + (modelData.mount === "/" ? " [ROOT]" : " [HOME]")
                                    color: Theme.surfaceText; font.pixelSize: Theme.fontSizeSmall - 3; font.weight: Font.Bold
                                }
                                Item { width: parent.width - parent.childrenRect.width - usedTxt.width }
                                Text { 
                                    id: usedTxt
                                    text: (modelData.percent || "0%")
                                    color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; anchors.right: parent.right
                                }
                            }
                            Rectangle {
                                width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1)
                                Rectangle {
                                    width: parent.width * root.getPercentValue(modelData.percent)
                                    height: parent.height; color: Theme.warning
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
