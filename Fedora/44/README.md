# LPI · Fedora 44

> **En preparación.** Esta carpeta reservará `lpi-fedora44.sh`, su documentación y su `Fondo/` cuando se pruebe en el HP ENVY 16.

Mientras tanto, el script de referencia es el de [Debian 13 (Trixie)](../../Debian/13/README.md).

## Diferencias a resolver respecto a Debian

- **Paquetes:** `dnf` en lugar de `apt`, y grupos o paquetes sueltos para mantener una instalación mínima.
- **NVIDIA:** driver de RPM Fusion (`akmod-nvidia`), con la clave de firma inscrita por `mokutil` para Secure Boot.
- **Firewall:** Fedora trae `firewalld` activo; no hace falta `ufw`.
- **Escritorio:** GNOME de Fedora ya usa Wayland y detecta la resolución de cada pantalla; revisar qué ajustes de Debian siguen haciendo falta.
- **Desarrollo:** comprobar qué lenguajes trae Fedora en versión reciente y cuáles conviene instalar desde su fuente oficial.
