# System Monitor Widget

Un widget de monitoreo de sistema en tiempo real para **DankMaterialShell** (entorno de escritorio basado en Hyprland).

## Descripción

System Monitor es un panel interactivo que muestra en tiempo real el estado completo de tu sistema operativo. Está diseñado para proporcionar una visión rápida y clara del rendimiento de tu máquina directamente en el escritorio.

## Características

### Información del Sistema
- **Hostname** y nombre del equipo
- **Sistema Operativo** y arquitectura
- **Versión del kernel**
- **Uptime** (tiempo de encendido)
- **Modelo del CPU** (ej: ThinkPad T480)
- **Cores**, frecuencia y governor del CPU

### Monitoreo en Tiempo Real

#### CPU
- Porcentaje de uso actual
- Gráfico de historial (últimos 60 segundos)
- Temperatura del procesador
- Información de cores y frecuencia
- Barra de progreso visual

#### RAM
- Uso en GB y porcentaje
- Gráfico de historial
- Barra de progreso visual

#### zRAM (Memoria Comprimida)
- Swap utilizado vs total
- Barra de progreso visual

#### Top 5 Procesos
- Procesos que más CPU consumen
- CPU % y uso de memoria de cada proceso
- Ordenados por consumo de CPU

#### Disco
- **Raíz (/)**: Uso del disco principal con gráfico de I/O
- **/home**: Uso del directorio de usuario
- Velocidad de lectura/escritura en tiempo real
- Barras de progreso visual

#### Red
- **SSID** de la red WiFi conectada
- Velocidad de **descarga** (↓) y **subida** (↑)
- Gráfico del historial de ambas direcciones
- Barra de señal WiFi

## Especificaciones Técnicas

- **Lenguaje**: QML (Qt Quick)
- **Framework**: Quickshell
- **Tema**: Material Design 3
- **Actualización**: Cada segundo
- **Historial**: 60 puntos de datos por métrica
- **Renderizado**: Canvas para gráficos eficientes

## Requisitos

- DankMaterialShell >= 1.0.0
- DgopService (para recolección de datos del sistema)
- NetworkService (para información de red)

## Uso

El widget se instala automáticamente en DankMaterialShell y aparece como un panel en el escritorio.

### Personalización

Puedes ajustar:
- Opacidad del fondo del widget
- Tamaño mínimo del widget
- Tema (Material Design 3)

## Estructura del Proyecto

```
SystemMonitor/
├── SystemMonitorDesktop.qml      # Componente principal del widget
├── SystemMonitorSettings.qml     # Panel de configuración
├── plugin.json                   # Metadatos del plugin
├── README.md                     # Este archivo
├── LICENSE                       # Licencia GNU GPL v3
├── .gitignore                    # Archivos ignorados por git
└── backup/                       # Copias de seguridad de versiones anteriores
```

## Licencia

Este proyecto está licenciado bajo la **GNU General Public License v3.0** - Ver archivo [LICENSE](LICENSE) para más detalles.

## Autor

Sistema Monitor para DankMaterialShell

## Notas

- Los gráficos se actualizan en tiempo real basados en los datos del sistema
- La información se recolecta a través de DgopService (servicio de monitoreo del sistema)
- Los datos se mantienen en un historial de 60 segundos para mostrar tendencias
- La temperatura del CPU cambia a rojo cuando supera 70°C como indicador de alerta

## Cambios Recientes

Ver el historial completo en `git log`.
