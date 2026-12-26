# envy16-debian

Prepara un Debian 13 (Trixie) mínimo en un HP ENVY 16 (Intel 13.ª gen, Iris Xe, NVIDIA RTX, audio Cirrus CS35L41), con el driver privativo de NVIDIA y **Secure Boot activo**.

## Uso

Tras una instalación mínima de Debian, con internet:

```bash
wget -O envy16-debian.sh https://raw.githubusercontent.com/Zsk1dr0W/envy16-debian/main/envy16-debian.sh
sudo bash envy16-debian.sh
sudo reboot
```

Al reiniciar aparece una pantalla azul: **Enroll MOK → Continue → Yes** y la contraseña temporal que inventaste. Usa solo letras y números, porque el teclado suele estar en inglés.

Si Secure Boot está apagado, actívalo después en la BIOS (F10). Luego comprueba el resultado:

```bash
sudo bash envy16-debian.sh --verificar
```

## Qué hace

- Activa `contrib`, `non-free` y `non-free-firmware`.
- Instala firmware, microcódigo, audio, gestión de energía, `git`, `gh` y `curl`.
- Instala NVIDIA con DKMS y comprueba que la firma de los módulos coincida con la clave.
- Activa en NVIDIA `modeset` y la conservación de la memoria de vídeo al suspender. Sin eso GDM desactiva Wayland y GNOME queda en X11, con una sola escala para la pantalla del equipo y el monitor externo; en Wayland cada pantalla tiene la suya, como en Fedora.
- Pone en cola la clave de DKMS para inscribirla en la UEFI.
- Pregunta qué escritorio instalar (GNOME, KDE Plasma, XFCE, Cinnamon o ninguno) y lo instala sin "recomendados": sin juegos, mapas, tiempo, suites ni widgets. GNOME es la referencia y los demás llevan el equivalente de cada aplicación suya: terminal, archivos, editor de texto, monitor del sistema, discos, calculadora, cámara, visor de imágenes y de PDF, Firefox e impresión. En KDE se desactiva el indexador Baloo.
- En GNOME deja por defecto, para todos los usuarios: tema oscuro y botones de minimizar, maximizar y cerrar en las ventanas.
- Instala Google Chrome desde el paquete oficial y `fonts-liberation`.
- Instala Claude Code (`claude`), Antigravity (`agy`) y Codex (`codex`) para tu usuario, con sus instaladores oficiales, y añade `~/.local/bin` al `PATH`.
- Instala lenguajes y herramientas de desarrollo:
  - PHP 8.4 (con las extensiones habituales de Laravel) y PostgreSQL 17, desde Debian. PostgreSQL arranca con el equipo, escucha solo en localhost y tiene un rol con tu usuario para usar `psql` sin contraseña.
  - Go en `/usr/local/go`, desde go.dev y verificado por SHA-256. Al repetir el script se actualiza a la última versión.
  - Node.js LTS desde el repositorio de NodeSource; se actualiza con apt.
  - Composer en `/usr/local/bin`, verificado por SHA-256.
  - Rust con rustup (perfil mínimo con clippy y rustfmt) y uv, para tu usuario.
- Desactiva SSH y activa `ufw`.
- Pasa el WiFi del instalador a NetworkManager, con la misma red y clave.

Para usar las herramientas de terminal sin reiniciar, ejecuta `source ~/.bashrc`. Después inicia sesión en cada una: `gh auth login`, `claude`, `agy` y `codex`.

Para actualizar el script, repite el mismo `wget -O`: sin `-O`, wget guarda la versión nueva como `envy16-debian.sh.1` y deja la anterior.

## Opciones

| Opción | Efecto |
|---|---|
| `--gnome` | GNOME mínimo |
| `--kde` | KDE Plasma mínimo |
| `--xfce` | XFCE mínimo |
| `--cinnamon` | Cinnamon mínimo |
| `--sin-escritorio` | Solo consola, sin Chrome |
| `--con-ssh` | Conserva SSH y lo permite en el firewall |
| `--extras` | Herramientas de diagnóstico gráfico y sensores |
| `--simular` | Muestra los pasos sin cambiar nada |
| `--verificar` | Comprueba el sistema |
| `--forzar` | Permite otros equipos |

## Notas

- En Acerca de, "Capacidad del disco" aparece como `(null)`: el SSD SK hynix PC801 no informa su capacidad total (TNVMCAP = 0) y udisks2 2.10, el de Debian 13, la toma de ahí. Se corrige con udisks2 2.12, que llegará con Debian 14. El disco funciona con normalidad y `--verificar` avisa cuando la versión corregida esté disponible.
- No borres `/var/lib/dkms/mok.key` ni `mok.pub`: firman los módulos en cada kernel nuevo.
- Los archivos modificados se respaldan en `/var/backups/envy16-debian`. La copia de `interfaces` contiene la clave del WiFi; bórrala cuando todo funcione.
- Los paquetes y la lógica están comprobados en un ENVY 16-h1xxx, pero el script aún no se ha ejecutado completo en una instalación desde cero.
