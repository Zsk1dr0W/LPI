# LPI · Linux Post Install

### Del instalador mínimo a un equipo de trabajo completo, en un solo comando

LPI reúne scripts de post-instalación probados en un mismo equipo, el **HP ENVY 16**, organizados por distribución y versión. Cada script parte de una instalación mínima y deja el sistema listo: drivers con Secure Boot, escritorio sin aplicaciones de relleno, herramientas de desarrollo y una comprobación final de todo el hardware.

![Bash](https://img.shields.io/badge/Bash-script-4EAA25?logo=gnubash&logoColor=white)
![Secure Boot](https://img.shields.io/badge/Secure%20Boot-activo-2E7D32)
![Hardware](https://img.shields.io/badge/HP-ENVY%2016-0096D6?logo=hp&logoColor=white)

## Distribuciones

| Distribución | Versión | Script | Estado |
|---|---|---|---|
| Debian | [13 (Trixie)](Debian/13/README.md) | `lpi-debian13.sh` | Probado con GNOME · `--verificar` sin fallos ni avisos |
| Debian | [14 (Forky)](Debian/14/README.md) | `lpi-debian14.sh` | En preparación |
| Fedora | [44](Fedora/44/README.md) | `lpi-fedora44.sh` | En preparación |
| Fedora | [45](Fedora/45/README.md) | `lpi-fedora45.sh` | En preparación |
| Rocky Linux | [8](Rocky/8/README.md) | `lpi-rocky8.sh` | Hardware probado con GNOME · script en preparación |
| Rocky Linux | [9](Rocky/9/README.md) | `lpi-rocky9.sh` | Hardware probado con GNOME · script en preparación |
| Rocky Linux | [10](Rocky/10/README.md) | `lpi-rocky10.sh` | Hardware probado con GNOME · script en preparación |

Cada carpeta tiene su propia documentación con la instalación paso a paso, las opciones y los problemas conocidos de esa versión.

## Inicio rápido

Desde la consola de la instalación mínima, con internet:

```bash
wget -O lpi-debian13.sh https://raw.githubusercontent.com/Zsk1dr0W/LPI/main/Debian/13/lpi-debian13.sh
sudo bash lpi-debian13.sh
```

Para ver qué haría sin cambiar nada, añade `--simular`. Para revisar el sistema después, `--verificar`.

## Hardware

| Componente | Modelo |
|---|---|
| Equipo | HP ENVY Laptop 16-h1xxx |
| Procesador | Intel Core i9-13900H (13.ª generación) |
| Gráficos | Intel Iris Xe + NVIDIA GeForce RTX 4060 Laptop |
| Pantalla | 2880x1800 a 120 Hz |
| Audio | Intel SOF con amplificadores Cirrus CS35L41 |
| Almacenamiento | SK hynix PC801 NVMe de 1 TB |
| Memoria | 32 GB |

Los scripts comprueban el modelo antes de empezar. En otros equipos se pueden usar con `--forzar`, bajo tu responsabilidad.

## Principios

- **Mínimo.** Sin paquetes recomendados ni aplicaciones de relleno: solo lo necesario para trabajar.
- **Fuentes oficiales.** Cada herramienta viene de su repositorio o instalador oficial, verificada por firma o suma SHA-256 cuando el proyecto la publica.
- **Seguro de repetir.** Detectan lo que ya está instalado y no lo vuelven a tocar; tus ajustes se conservan.
- **Verificable.** `--verificar` revisa drivers, hardware, red, seguridad y herramientas, y termina con un recuento de fallos y avisos.
- **Sin datos personales.** Los scripts no contienen claves, usuarios ni redes.

## Estructura

```
LPI/
├── README.md
└── <Distribución>/
    └── <Versión>/
        ├── lpi-<distribución><versión>.sh
        ├── README.md
        └── Fondo/           fondo de pantalla opcional (--fondo)
```

Una distribución o versión nueva se añade con su propia carpeta, su script `lpi-<distribución><versión>.sh` y su README, y una fila en la tabla de distribuciones.
