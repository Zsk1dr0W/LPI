# LPI · Debian 14 (Forky)

> **En preparación.** Debian 14 aún no tiene versión estable. Esta carpeta reservará `lpi-debian14.sh`, su documentación y su `Fondo/` cuando se pueda probar en el HP ENVY 16.

Mientras tanto, usa el script de [Debian 13 (Trixie)](../13/README.md).

## Pendiente de revisar al migrar desde Debian 13

- **udisks2 2.12.0 o posterior:** debería corregir la capacidad del disco en *Acerca de*; si es así, quitar el aviso de `--verificar`.
- **Versiones de PHP y PostgreSQL** de los repositorios de Debian, y los repositorios oficiales de Node.js para la nueva versión.
- **Driver NVIDIA** de Debian: Wayland, firma con Secure Boot y ahorro de energía (RTD3).
- **Lista mínima de GNOME** y extensiones (AppIndicator) con la nueva versión.
