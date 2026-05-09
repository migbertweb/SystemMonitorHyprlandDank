import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.Modules.Plugins

DesktopPluginComponent {
    id: root
    
    minWidth: 180
    minHeight: 280 

    property real bgOpacity: (pluginData.backgroundOpacity ?? 80) / 100

    // --- LÓGICA DE HISTORIALES ---
    property var cpuHistory: []
    property var ramHistory: []
    readonly property int historySize: 60

    function updateHistories() {
        if (typeof DgopService !== "undefined") {
            var cHistory = cpuHistory.slice();
            cHistory.push(DgopService.cpuUsage || 0);
            if (cHistory.length > historySize) cHistory.shift();
            cpuHistory = cHistory;

            var rHistory = ramHistory.slice();
            rHistory.push(DgopService.memoryUsage || 0);
            if (rHistory.length > historySize) rHistory.shift();
            ramHistory = rHistory;
        }
    }

    function formatGB(kb) {
        if (!kb || kb < 0) return "0.0G";
        return (kb / (1024 * 1024)).toFixed(1) + "G";
    }

    SystemClock {
        precision: SystemClock.Seconds
        onDateChanged: { root.updateHistories(); }
    }

    Component.onCompleted: {
        if (typeof DgopService !== "undefined") {
            DgopService.addRef(["system", "cpu", "memory"]);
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
            spacing: 6

            // --- ENCABEZADO EXPANDIDO ---
            Column {
                id: headerArea
                width: parent.width
                spacing: 1
                Text {
                    width: parent.width
                    text: (typeof DgopService !== "undefined" ? DgopService.hostname : "SYSTEM MONITOR")
                    color: Theme.primary
                    font.pixelSize: Theme.fontSizeMedium
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: (typeof DgopService !== "undefined") 
                          ? DgopService.kernelVersion + " (" + DgopService.architecture + ")"
                          : "Linux --"
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall - 3
                    elide: Text.ElideRight
                }
                Text {
                    width: parent.width
                    text: "Uptime: " + (typeof DgopService !== "undefined" ? DgopService.shortUptime : "--")
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall - 3
                }
            }

            // --- SECCIÓN CPU ---
            Item {
                id: cpuSection
                width: parent.width
                height: Math.max(70, (parent.height * 0.22))

                Text {
                    id: cpuLabel
                    text: "CPU"
                    color: Theme.primary
                    font.pixelSize: Theme.fontSizeSmall - 1
                    font.weight: Font.Bold
                    anchors.left: parent.left
                    anchors.top: parent.top
                }

                Text {
                    id: cpuModelTxt
                    text: (typeof DgopService !== "undefined" ? DgopService.cpuModel : "--")
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall - 4
                    font.italic: true
                    anchors.left: cpuLabel.right
                    anchors.leftMargin: 6
                    anchors.verticalCenter: cpuLabel.verticalCenter
                    width: parent.width - cpuLabel.width - tempTxt.width - 20
                    elide: Text.ElideRight
                }

                Text {
                    id: tempTxt
                    property real temp: (typeof DgopService !== "undefined") ? DgopService.cpuTemperature : 0
                    text: temp > 0 ? temp.toFixed(0) + "°C" : "--°C"
                    color: temp > 80 ? Theme.error : (temp > 65 ? Theme.warning : Theme.surfaceVariantText)
                    font.pixelSize: Theme.fontSizeSmall - 1
                    font.weight: Font.Bold
                    anchors.right: parent.right
                    anchors.top: parent.top
                }

                Text {
                    id: cpuPercent
                    text: (typeof DgopService !== "undefined" ? Math.round(DgopService.cpuUsage) : 0) + "%"
                    color: Theme.surfaceText
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.Medium
                    font.family: "Monospace"
                    anchors.left: parent.left
                    anchors.top: cpuLabel.bottom
                    anchors.topMargin: -2
                }

                Canvas {
                    id: cpuCanvas
                    anchors.fill: parent
                    anchors.topMargin: 22
                    anchors.bottomMargin: 15
                    z: -1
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
                    anchors.bottom: cpuDetails.top
                    anchors.bottomMargin: 2
                    width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1)
                    Rectangle {
                        width: parent.width * (typeof DgopService !== "undefined" ? Math.min(100, DgopService.cpuUsage) / 100 : 0)
                        height: parent.height; color: Theme.primary
                    }
                }

                Text {
                    id: cpuDetails
                    anchors.bottom: parent.bottom; anchors.left: parent.left; width: parent.width
                    text: (typeof DgopService !== "undefined") ? (DgopService.cpuFrequency ? (DgopService.cpuFrequency / 1000).toFixed(2) + "GHz " : "") + (DgopService.cpuGovernor ? "| " + DgopService.cpuGovernor : "") : "--"
                    color: Theme.surfaceVariantText; font.pixelSize: Theme.fontSizeSmall - 3; elide: Text.ElideRight
                }
            }

            // --- SECCIÓN RAM ---
            Item {
                id: ramSection
                width: parent.width
                height: Math.max(60, (parent.height * 0.22))

                Text {
                    id: ramLabel
                    text: "RAM"
                    color: Theme.secondary
                    font.pixelSize: Theme.fontSizeSmall - 1
                    font.weight: Font.Bold
                    anchors.left: parent.left
                    anchors.top: parent.top
                }

                Text {
                    text: (typeof DgopService !== "undefined") 
                          ? formatGB(DgopService.usedMemoryKB) + " / " + formatGB(DgopService.totalMemoryKB)
                          : "-- / --"
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall - 2
                    font.weight: Font.Medium
                    anchors.right: parent.right
                    anchors.top: parent.top
                }

                Text {
                    id: ramPercent
                    text: (typeof DgopService !== "undefined" ? Math.round(DgopService.memoryUsage) : 0) + "%"
                    color: Theme.surfaceText
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.Medium
                    font.family: "Monospace"
                    anchors.left: parent.left
                    anchors.top: ramLabel.bottom
                    anchors.topMargin: -2
                }

                Canvas {
                    id: ramCanvas
                    anchors.fill: parent
                    anchors.topMargin: 18
                    anchors.bottomMargin: 10
                    z: -1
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
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1)
                    Rectangle {
                        width: parent.width * (typeof DgopService !== "undefined" ? Math.min(100, DgopService.memoryUsage) / 100 : 0)
                        height: parent.height; color: Theme.secondary
                    }
                }
            }

            // --- SECCIÓN zRAM ---
            Item {
                id: zramSection
                width: parent.width
                height: Math.max(40, (parent.height * 0.12))

                Text {
                    id: zramLabel
                    text: "zRAM"
                    color: Theme.tertiary 
                    font.pixelSize: Theme.fontSizeSmall - 1
                    font.weight: Font.Bold
                    anchors.left: parent.left
                    anchors.top: parent.top
                }

                Text {
                    text: (typeof DgopService !== "undefined" && DgopService.totalSwapKB > 0) 
                          ? formatGB(DgopService.usedSwapKB || (DgopService.swapUsage / 100 * DgopService.totalSwapKB)) + " / " + formatGB(DgopService.totalSwapKB)
                          : "0.0G / 0.0G"
                    color: Theme.surfaceVariantText
                    font.pixelSize: Theme.fontSizeSmall - 2
                    font.weight: Font.Medium
                    anchors.right: parent.right
                    anchors.top: parent.top
                }

                Text {
                    id: zramPercent
                    text: (typeof DgopService !== "undefined" ? Math.round(DgopService.swapUsage || 0) : 0) + "%"
                    color: Theme.surfaceText
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.Medium
                    font.family: "Monospace"
                    anchors.left: parent.left
                    anchors.top: zramLabel.bottom
                    anchors.topMargin: -2
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    width: parent.width; height: 1.5; color: Theme.withAlpha(Theme.outline, 0.1)
                    Rectangle {
                        width: parent.width * (typeof DgopService !== "undefined" ? Math.min(100, DgopService.swapUsage || 0) / 100 : 0)
                        height: parent.height; color: Theme.tertiary
                    }
                }
            }
        }
    }
}
