# LPI · Rocky Linux 9

> **En preparación.** El hardware del HP ENVY 16 ya se probó con Rocky Linux 9 y GNOME, y funcionó. Falta escribir `lpi-rocky9.sh`, su documentación y su `Fondo/`.

Mientras tanto, el script de referencia es el de [Debian 13 (Trixie)](../../Debian/13/README.md).

## Diferencias a resolver respecto a Debian

- **Paquetes:** `dnf` en lugar de `apt`, con EPEL para lo que no trae la distribución y una instalación mínima.
- **NVIDIA:** driver desde el repositorio oficial de NVIDIA para RHEL 9 o desde ELRepo, con la clave de firma inscrita por `mokutil` para Secure Boot.
- **Firewall:** Rocky trae `firewalld` activo; no hace falta `ufw`.
- **Desarrollo:** los lenguajes de Rocky suelen quedar atrás; revisar cuáles vienen como módulos o flujos de aplicación y cuáles instalar desde su fuente oficial.
