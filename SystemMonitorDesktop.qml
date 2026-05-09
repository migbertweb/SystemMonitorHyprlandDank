import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.Modules.Plugins

DesktopPluginComponent {
    id: root
    
    minWidth: 200
    minHeight: 650 // Aumentado para acomodar procesos

    property real bgOpacity: (pluginData.backgroundOpacity ?? 80) / 100

    // --- LÓGICA DE HISTORIALES ---
    property var cpuHistory: []
    property var ramHistory: []
    property var diskHistory: []
    property var netRxHistory: []
    property var netTxHistory: []
    readonly property int historySize: 60

    function updateHistories() {
        if (typeof DgopService !== "undefined") {
            cpuHistory = addToHistory(cpuHistory, DgopService.cpuUsage || 0);
            ramHistory = addToHistory(ramHistory, DgopService.memoryUsage || 0);
            diskHistory = addToHistory(diskHistory, (DgopService.diskReadRate || 0) + (DgopService.diskWriteRate || 0));
            netRxHistory = addToHistory(netRxHistory, DgopService.networkRxRate || 0);
            netTxHistory = addToHistory(netTxHistory, DgopService.networkTxRate || 0);
        }
    }

    function addToHistory(arr, val) {
        var newArr = arr.slice();
        newArr.push(val);
        if (newArr.length > historySize) newArr.shift();
        return newArr;
    }

    // --- LÓGICA DE PROCESOS ---
    readonly property var topProcesses: {
        if (!DgopService.processes) return [];
        var procs = DgopService.processes.slice();
        procs.sort((a, b) => (b.cpu || 0) - (a.cpu || 0));
        return procs.slice(0, 5);
    }

    // --- LÓGICA DE DISCO ---
    function findMount(mountPath) {
        if (!DgopService.diskMounts || DgopService.diskMounts.length === 0) {
            return null;
        }
        for (var i = 0; i < DgopService.diskMounts.length; i++) {
            if (DgopService.diskMounts[i].mount === mountPath) {
                return DgopService.diskMounts[i];
            }
        }
        return null;
    }

    readonly property var rootMount: findMount("/")
    readonly property var homeMount: findMount("/home")

    function getUsagePercent(mount) {
        if (!mount || !mount.percent) {
            return 0;
        }
        var percentStr = mount.percent.replace("%", "");
        return parseFloat(percentStr) || 0;
    }

    readonly property real rootUsagePercent: getUsagePercent(rootMount)
    readonly property real homeUsagePercent: getUsagePercent(homeMount)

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

    SystemClock {
        precision: SystemClock.Seconds
        onDateChanged: { root.updateHistories(); }
    }

    Component.onCompleted: {
        if (typeof DgopService !== "undefined") {
            // Aseguramos que 'processes' esté en la suscripción
            DgopService.addRef(["system", "cpu", "memory", "disk", "diskmounts", "network", "processes"]);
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
            anchors.margins: 12
            spacing: 10

            // --- ENCABEZADO ---
            Row {
                width: parent.width; spacing: 8

                // Columna 1: Info del sistema
                Column {
                    width: parent.width * 0.5; spacing: 2
                    Text { width: parent.width; text: (typeof DgopService !== "undefined" ? DgopService.hostname : "SYSTEM MONITOR"); color: Theme.primary; font.pixelSize: Theme.fontSizeSmall; font.weight: Font.Bold; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
                    Text { width: parent.width; text: (typeof DgopService !== "undefined") ? (DgopService.osName || "Linux") + " (" + (DgopService.architecture || "--") + ")" : "Linux --"; color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; horizontalAlignment: Text.AlignHCenter }
                    Text { width: parent.width; text: (typeof DgopService !== "undefined") ? DgopService.kernelVersion : "--"; color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; horizontalAlignment: Text.AlignHCenter }
                    Text { width: parent.width; text: "Uptime: " + (typeof DgopService !== "undefined" ? DgopService.shortUptime : "--"); color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; horizontalAlignment: Text.AlignHCenter }
                }

                // Columna 2: Info del CPU (ThinkPad T480)
                Column {
                    width: parent.width * 0.5; spacing: 2
                    Text { width: parent.width; text: "ThinkPad T480"; color: Theme.primary; font.pixelSize: Theme.fontSizeSmall; font.weight: Font.Bold; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
                    Text { width: parent.width; text: (DgopService.cpuModel || "--").split(" ").slice(0, 6).join(" "); color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight }
                    Text { width: parent.width; text: (DgopService.cpuThreads ? DgopService.cpuThreads + " cores" : "--") + " @ " + (DgopService.cpuFrequency ? (DgopService.cpuFrequency/1000).toFixed(2)+" GHz" : "--"); color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; horizontalAlignment: Text.AlignHCenter }
                    Text { width: parent.width; text: "Governor: " + (DgopService.cpuGovernor || "--"); color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; horizontalAlignment: Text.AlignHCenter }
                }
            }

            // --- SECCIÓN CPU ---
            Item {
                width: parent.width; height: 75
                Text { text: "CPU"; color: Theme.primary; font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold; anchors.left: parent.left; anchors.top: parent.top }
                Text { text: (typeof DgopService !== "undefined" ? DgopService.cpuTemperature.toFixed(0) + "°C" : "--°C"); color: DgopService.cpuTemperature > 70 ? Theme.error : Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold; anchors.right: parent.right; anchors.top: parent.top }
                Text { text: (typeof DgopService !== "undefined" ? Math.round(DgopService.cpuUsage) : 0) + "%"; color: Theme.surfaceText; font.pixelSize: Theme.fontSizeLarge; font.weight: Font.Medium; font.family: "Monospace"; anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: 15 }
                Canvas {
                    id: cpuCanvas
                    anchors.fill: parent; anchors.topMargin: 20; anchors.bottomMargin: 15; z: -1
                    renderStrategy: Canvas.Cooperative
                    onAvailableChanged: if (available) requestPaint()
                    onPaint: {
                        if (!available || root.cpuHistory.length < 2) return;
                        var ctx = getContext("2d"); ctx.reset();
                        var w = width, h = height, step = w / (root.historySize - 1);
                        ctx.beginPath(); ctx.lineWidth = 1.2; ctx.strokeStyle = Theme.primary;
                        for (var i = 0; i < root.cpuHistory.length; i++) { var x = i * step, y = h - (root.cpuHistory[i] / 100 * h); if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y); }
                        ctx.stroke(); ctx.lineTo(root.cpuHistory.length * step, h); ctx.lineTo(0, h); ctx.closePath(); ctx.fillStyle = Theme.withAlpha(Theme.primary, 0.08); ctx.fill();
                    }
                    Connections { target: root; function onCpuHistoryChanged() { cpuCanvas.requestPaint() } }
                }
                Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: 12; width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1); Rectangle { width: parent.width * (DgopService.cpuUsage / 100); height: parent.height; color: Theme.primary } }
                Text { anchors.bottom: parent.bottom; width: parent.width; text: (DgopService.cpuThreads ? DgopService.cpuThreads + "T" : "--") + " | " + (DgopService.cpuFrequency ? (DgopService.cpuFrequency/1000).toFixed(2)+"GHz" : "--") + " | " + (DgopService.cpuGovernor || "--"); color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3 }
            }

            // --- SECCIÓN RAM ---
            Item {
                width: parent.width; height: 75
                Text { text: "RAM"; color: Theme.secondary; font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold; anchors.left: parent.left; anchors.top: parent.top }
                Text { text: formatGB(DgopService.usedMemoryKB) + " / " + formatGB(DgopService.totalMemoryKB); color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 2; anchors.right: parent.right; anchors.top: parent.top }
                Text { text: Math.round(DgopService.memoryUsage) + "%"; color: Theme.surfaceText; font.pixelSize: Theme.fontSizeLarge; font.weight: Font.Medium; font.family: "Monospace"; anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: 15 }
                Canvas {
                    id: ramCanvas
                    anchors.fill: parent; anchors.topMargin: 20; anchors.bottomMargin: 10; z: -1
                    renderStrategy: Canvas.Cooperative
                    onAvailableChanged: if (available) requestPaint()
                    onPaint: {
                        if (!available || root.ramHistory.length < 2) return;
                        var ctx = getContext("2d"); ctx.reset();
                        var w = width, h = height, step = w / (root.historySize - 1);
                        ctx.beginPath(); ctx.lineWidth = 1.2; ctx.strokeStyle = Theme.secondary;
                        for (var i = 0; i < root.ramHistory.length; i++) { var x = i * step, y = h - (root.ramHistory[i] / 100 * h); if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y); }
                        ctx.stroke(); ctx.lineTo(root.ramHistory.length * step, h); ctx.lineTo(0, h); ctx.closePath(); ctx.fillStyle = Theme.withAlpha(Theme.secondary, 0.08); ctx.fill();
                    }
                    Connections { target: root; function onRamHistoryChanged() { ramCanvas.requestPaint() } }
                }
                Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: 2; width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1); Rectangle { width: parent.width * (DgopService.memoryUsage / 100); height: parent.height; color: Theme.secondary } }
            }

            // --- SECCIÓN zRAM ---
            Item {
                width: parent.width; height: 45
                Text { text: "zRAM"; color: Theme.surfaceText; font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold; anchors.left: parent.left; anchors.top: parent.top }
                Text { text: formatGB(DgopService.usedSwapKB) + " / " + formatGB(DgopService.totalSwapKB); color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 2; anchors.right: parent.right; anchors.top: parent.top }
                Text { 
                    property real zUsage: DgopService.totalSwapKB > 0 ? (DgopService.usedSwapKB / DgopService.totalSwapKB) * 100 : 0
                    text: Math.round(zUsage) + "%"; color: Theme.surfaceText; font.pixelSize: Theme.fontSizeLarge; font.weight: Font.Medium; font.family: "Monospace"; anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: 12 
                }
                Rectangle { 
                    anchors.bottom: parent.bottom; width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1)
                    Rectangle { 
                        property real zUsage: DgopService.totalSwapKB > 0 ? (DgopService.usedSwapKB / DgopService.totalSwapKB) * 100 : 0
                        width: parent.width * (zUsage / 100); height: parent.height; color: Theme.tertiary 
                    } 
                }
            }

            // --- SECCIÓN PROCESOS (NUEVA) ---
            Column {
                width: parent.width; spacing: 4
                Text { text: "TOP PROCESOS"; color: Theme.primary; font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold }
                Row {
                    width: parent.width; spacing: 5;
                    Text { text: "PROCESS"; color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; font.weight: Font.Bold; width: parent.width * 0.6; }
                    Text { text: "CPU %"; color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; font.weight: Font.Bold; width: parent.width * 0.2; horizontalAlignment: Text.AlignRight }
                    Text { text: "MEM"; color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; font.weight: Font.Bold; width: parent.width * 0.2; horizontalAlignment: Text.AlignRight; rightPadding: 5 }
                }
                Repeater {
                    model: root.topProcesses
                    Row {
                        width: parent.width; spacing: 5
                        Text { text: modelData.command || "unknown"; color: Theme.surfaceText; font.pixelSize: Theme.fontSizeSmall - 3; width: parent.width * 0.6; elide: Text.ElideRight }
                        Text { text: (modelData.cpu || 0).toFixed(1) + "%"; color: Theme.primary; font.pixelSize: Theme.fontSizeSmall - 3; width: parent.width * 0.2; horizontalAlignment: Text.AlignRight }
                        Text { text: (modelData.memoryKB ? (modelData.memoryKB/1024).toFixed(0) + "M" : "--"); color: Theme.secondary; font.pixelSize: Theme.fontSizeSmall - 3; width: parent.width * 0.2; horizontalAlignment: Text.AlignRight; rightPadding: 5 }
                    }
                }
            }

                        // --- SECCIÓN DISCO I/O ---
            Item {
                width: parent.width; height: 75
                visible: root.rootMount !== null

                Text { text: "DISK (/)"; color: Theme.warning; font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold; anchors.left: parent.left; anchors.top: parent.top }
                Text { text: (root.rootMount ? root.rootMount.used : "--") + " / " + (root.rootMount ? root.rootMount.size : "--"); color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 1; anchors.right: parent.right; anchors.top: parent.top }
                Text { text: root.rootUsagePercent.toFixed(0) + "%"; color: Theme.surfaceText; font.pixelSize: Theme.fontSizeLarge; font.weight: Font.Medium; font.family: "Monospace"; anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: 15 }
                Canvas {
                    id: diskCanvas
                    anchors.fill: parent; anchors.topMargin: 20; anchors.bottomMargin: 15; z: -1
                    renderStrategy: Canvas.Cooperative
                    onAvailableChanged: if (available) requestPaint()
                    onPaint: {
                        if (!available || root.diskHistory.length < 2) return;
                        var ctx = getContext("2d"); ctx.reset();
                        var w = width, h = height, step = w / (root.historySize - 1);
                        var maxIO = 1048576; for (var k=0; k<root.diskHistory.length; k++) maxIO = Math.max(maxIO, root.diskHistory[k]);
                        ctx.beginPath(); ctx.lineWidth = 1.2; ctx.strokeStyle = Theme.warning;
                        for (var i = 0; i < root.diskHistory.length; i++) { var x = i * step, y = h - (root.diskHistory[i] / maxIO * h); if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y); }
                        ctx.stroke(); ctx.lineTo(root.diskHistory.length * step, h); ctx.lineTo(0, h); ctx.closePath(); ctx.fillStyle = Theme.withAlpha(Theme.warning, 0.08); ctx.fill();
                    }
                    Connections { target: root; function onDiskHistoryChanged() { diskCanvas.requestPaint() } }
                }
                Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: 12; width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1); Rectangle { width: parent.width * (root.rootUsagePercent / 100); height: parent.height; color: Theme.warning } }
                Text { anchors.bottom: parent.bottom; width: parent.width; text: "R: " + formatRate(DgopService.diskReadRate) + " | W: " + formatRate(DgopService.diskWriteRate); color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 2 }
            }
            Item {
                width: parent.width; height: 45
                visible: root.homeMount !== null

                Text { text: "DISK (/home)"; color: Theme.warning; font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold; anchors.left: parent.left; anchors.top: parent.top }
                Text { text: (root.homeMount ? root.homeMount.used : "--") + " / " + (root.homeMount ? root.homeMount.size : "--"); color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 1; anchors.right: parent.right; anchors.top: parent.top }
                Text { text: root.homeUsagePercent.toFixed(0) + "%"; color: Theme.surfaceText; font.pixelSize: Theme.fontSizeLarge; font.weight: Font.Medium; font.family: "Monospace"; anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: 12 }

                Rectangle {
                    anchors.bottom: parent.bottom; width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1)
                    Rectangle {
                        width: parent.width * (root.homeUsagePercent / 100); height: parent.height; color: Theme.warning
                    }
                }
            }

            // --- SECCIÓN NETWORK ---
            Item {
                width: parent.width; height: 75
                Text { text: "NETWORK"; color: Theme.primary; font.pixelSize: Theme.fontSizeSmall - 1; font.weight: Font.Bold; anchors.left: parent.left; anchors.top: parent.top }
                Text { text: (typeof NetworkService !== "undefined" ? NetworkService.essid : "--"); color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; anchors.right: parent.right; anchors.top: parent.top }
                Row {
                    anchors.left: parent.left; anchors.top: parent.top; anchors.topMargin: 15; spacing: 15
                    Text { text: "↓ " + formatRate(DgopService.networkRxRate); color: Theme.primary; font.pixelSize: Theme.fontSizeMedium; font.family: "Monospace" }
                    Text { text: "↑ " + formatRate(DgopService.networkTxRate); color: "#F97316"; font.pixelSize: Theme.fontSizeMedium; font.family: "Monospace" }
                }
                Canvas {
                    id: networkCanvas
                    anchors.fill: parent; anchors.topMargin: 20; anchors.bottomMargin: 15; z: -1
                    renderStrategy: Canvas.Cooperative
                    onAvailableChanged: if (available) requestPaint()
                    onPaint: {
                        if (!available || root.netRxHistory.length < 2 || root.netTxHistory.length < 2) return;
                        var ctx = getContext("2d"); ctx.reset();
                        var w = width, h = height, step = w / (root.historySize - 1);
                        var maxRx = 1048576, maxTx = 1048576;
                        for (var k=0; k<root.netRxHistory.length; k++) maxRx = Math.max(maxRx, root.netRxHistory[k]);
                        for (var k=0; k<root.netTxHistory.length; k++) maxTx = Math.max(maxTx, root.netTxHistory[k]);
                        ctx.beginPath(); ctx.lineWidth = 1.2; ctx.strokeStyle = Theme.primary;
                        for (var i = 0; i < root.netRxHistory.length; i++) { var x = i * step, y = h - (root.netRxHistory[i] / maxRx * h); if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y); }
                        ctx.stroke(); ctx.lineTo(root.netRxHistory.length * step, h); ctx.lineTo(0, h); ctx.closePath(); ctx.fillStyle = Theme.withAlpha(Theme.primary, 0.15); ctx.fill();
                        ctx.beginPath(); ctx.lineWidth = 1.2; ctx.strokeStyle = "#F97316";
                        for (var i = 0; i < root.netTxHistory.length; i++) { var x = i * step, y = h - (root.netTxHistory[i] / maxTx * h); if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y); }
                        ctx.stroke(); ctx.lineTo(root.netTxHistory.length * step, h); ctx.lineTo(0, h); ctx.closePath(); ctx.fillStyle = Theme.withAlpha("#F97316", 0.15); ctx.fill();
                    }
                    Connections { target: root; function onNetRxHistoryChanged() { networkCanvas.requestPaint() } }
                    Connections { target: root; function onNetTxHistoryChanged() { networkCanvas.requestPaint() } }
                }
                Rectangle { anchors.bottom: parent.bottom; anchors.bottomMargin: 2; width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1); Rectangle { width: parent.width * ((typeof NetworkService !== "undefined" ? NetworkService.signal : 0) / 100); height: parent.height; color: Theme.primary } }
            }
        }
    }
}
