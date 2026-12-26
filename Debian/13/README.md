# LPI · Debian 13 (Trixie)

### Debian 13 a punto en el HP ENVY 16, en un solo comando

[← LPI](../../README.md)

`lpi-debian13.sh` convierte una instalación mínima de **Debian 13 (Trixie)** en un sistema de trabajo completo para el **HP ENVY 16**: driver privativo de NVIDIA con **Secure Boot activo**, escritorio a elección sin aplicaciones de relleno, herramientas de desarrollo y una comprobación final de todo el equipo.

![Debian 13](https://img.shields.io/badge/Debian-13%20Trixie-A81D33?logo=debian&logoColor=white)
![Secure Boot](https://img.shields.io/badge/Secure%20Boot-activo-2E7D32)
![Bash](https://img.shields.io/badge/Bash-script-4EAA25?logo=gnubash&logoColor=white)

## Características

- **NVIDIA con Secure Boot.** DKMS compila y firma el driver con una clave propia, que se inscribe en la UEFI. El script comprueba la firma de cada módulo antes de continuar.
- **Wayland con escala por pantalla.** La pantalla del equipo y el monitor externo reciben cada uno su escala, como en Fedora.
- **Escritorio a elección.** GNOME, KDE Plasma, XFCE o Cinnamon, sin juegos, suites ni widgets.
- **Entorno de desarrollo listo.** Go, Rust, PHP, Composer, uv, Node.js, pnpm y PostgreSQL, con paquetes globales sin `sudo` y la carpeta `~/Developer` con su propio icono.
- **Detalles de uso diario.** Chrome como único navegador, iconos de bandeja, fuentes de programación, asteriscos en la contraseña de sudo y arranque rápido.
- **Personalización opcional.** Con `--fondo`, el fondo Debian Rojo adaptado a cada pantalla, horizontal o vertical.
- **Firmware al día.** fwupd vigila LVFS y `--verificar` avisa cuando hay algo nuevo.
- **Seguro de repetir.** Detecta lo que ya está instalado y no lo vuelve a tocar.
- **Verificación integrada.** `--verificar` revisa hardware, drivers, red, seguridad y herramientas.

## Requisitos

| | |
|---|---|
| Equipo | HP ENVY 16 con NVIDIA (probado en el ENVY 16-h1xxx con RTX 4060) |
| Sistema | Debian 13 instalado con la ISO *netinst*, sin entorno de escritorio |
| Arranque | Modo UEFI, arquitectura amd64 |
| Red | Internet durante la instalación; el WiFi configurado en el instalador sirve |
| Usuario | Una cuenta con `sudo`, o acceso como root con `su -` |

Otros equipos se pueden usar con `--forzar`, bajo tu responsabilidad.

## Instalación

**1. Descarga y ejecuta el script** desde la consola, con tu usuario:

```bash
wget -O lpi-debian13.sh https://raw.githubusercontent.com/Zsk1dr0W/LPI/main/Debian/13/lpi-debian13.sh
sudo bash lpi-debian13.sh
```

Al empezar, pregunta qué escritorio instalar. Más adelante pide una **contraseña temporal** para inscribir la clave de Secure Boot: usa solo letras y números, porque la pantalla donde se confirma suele tener el teclado en inglés.

**2. Reinicia** con `sudo reboot`. Aparece una pantalla azul (MOK Manager): elige **Enroll MOK → Continue → Yes**, escribe la contraseña temporal y luego **Reboot**.

**3. Activa Secure Boot** en la BIOS (F10) si estaba apagado.

**4. Comprueba el resultado:**

```bash
sudo bash lpi-debian13.sh --verificar
```

**5. Inicia sesión** en las herramientas que lo requieren: `gh auth login`, `claude`, `agy` y `codex`.

## Qué instala

### Sistema y hardware

| Área | Detalle |
|---|---|
| Repositorios | Activa `contrib`, `non-free` y `non-free-firmware`, y actualiza el sistema |
| Firmware | Microcódigo Intel, WiFi, gráficos Intel, audio Cirrus CS35L41 y SOF |
| Actualizaciones de firmware | `fwupd`, que consulta LVFS cada hora; nunca instala nada sin que lo pidas. Incluye el componente firmado para actualizar firmware UEFI con Secure Boot |
| NVIDIA | Driver con DKMS firmado para Secure Boot, `modeset` y conservación de la memoria de vídeo al suspender |
| Audio | PipeWire y WirePlumber, con soporte Bluetooth |
| Energía | `thermald`, `power-profiles-daemon` y `fstrim` semanal |
| Arranque | Menú de GRUB oculto durante 1 segundo (`Esc` lo muestra), en `/etc/default/grub.d/lpi.cfg` |
| Red | Mueve el WiFi del instalador a NetworkManager, con la misma red y clave |
| Seguridad | Firewall `ufw` activo (entrada bloqueada) y SSH desactivado |
| sudo | Muestra un asterisco por cada carácter al escribir la contraseña, como en Ubuntu y Fedora |
| Utilidades | `git`, `gh`, `curl` y `build-essential` |

### Escritorio

Se instala sin paquetes recomendados. GNOME es la referencia; los demás llevan el equivalente de cada aplicación suya.

| | GNOME | KDE Plasma | XFCE | Cinnamon |
|---|---|---|---|---|
| Sesión | Wayland | Wayland | X11 | X11 |
| Terminal | Terminal | Konsole | Terminal XFCE | Terminal |
| Archivos | Nautilus | Dolphin | Thunar | Nemo |
| Editor de texto | Editor de texto | Kate | Mousepad | Editor de texto |
| Monitor del sistema | Monitor del sistema | Monitor del sistema | Gestor de tareas | Monitor del sistema |
| Discos | Discos | Partition Manager | Discos | Discos |
| Calculadora | Calculadora | KCalc | Calculadora | Calculadora |
| Cámara | Cámara | Kamoso | Cámara | Cámara |
| Imágenes / PDF | Loupe / Evince | Gwenview / Okular | Ristretto / Atril | Loupe / Evince |

Todos incluyen impresión, códecs, fuentes Noto y las fuentes de programación **JetBrains Mono** y **Fira Code**, con ligaduras. El navegador es Google Chrome (ver Aplicaciones). KDE, XFCE y Cinnamon añaden capturas de pantalla y un descompresor, que GNOME ya trae integrados. En KDE se desactiva el indexador de archivos Baloo.

En GNOME quedan por defecto, para todos los usuarios: el **tema oscuro**, los botones de **minimizar, maximizar y cerrar**, **JetBrains Mono** como fuente monoespaciada y los **iconos de bandeja** en la barra superior (extensión AppIndicator), que necesitan aplicaciones como Discord, Dropbox o los clientes VPN. Cada usuario puede cambiarlos en Ajustes o en Extensiones.

### Aplicaciones

| Aplicación | Origen | Actualización |
|---|---|---|
| Google Chrome | Paquete oficial de Google; navegador predeterminado y único | `apt` |
| Claude Code (`claude`) | Instalador oficial, en tu usuario | La de la propia herramienta |
| Antigravity (`agy`) | Instalador oficial, en tu usuario | La de la propia herramienta |
| Codex (`codex`) | Instalador oficial, en tu usuario | La de la propia herramienta |

Chrome queda como navegador predeterminado para todos los usuarios (cada uno puede elegir otro en Ajustes). Firefox no se instala: si un equipo ya lo tiene, el script lo desinstala una vez que Chrome está instalado, sin tocar los perfiles de `~/.mozilla`. Si Chrome no se pudiera descargar, se instala Firefox como respaldo.

### Desarrollo

| Herramienta | Origen | Ubicación | Actualización |
|---|---|---|---|
| PHP 8.4 | Debian, con las extensiones habituales de Laravel | Sistema | `apt` |
| PostgreSQL 17 | Debian | Sistema | `apt` |
| Go | go.dev, verificado por SHA-256 | `/usr/local/go` | Repitiendo el script |
| Node.js LTS y npm | Repositorio de NodeSource | Sistema; paquetes globales en `~/.local` | `apt` |
| pnpm | npm, con su binario nativo para Linux | `~/.local` | `pnpm self-update` |
| Composer | getcomposer.org, verificado por SHA-256 | `/usr/local/bin` | Repitiendo el script |
| Rust | rustup, perfil mínimo con clippy y rustfmt | `~/.cargo` | `rustup update` |
| uv | Instalador oficial de Astral | `~/.local/bin` | `uv self update` |

PostgreSQL arranca con el equipo, escucha solo en `localhost` y tiene un rol con tu usuario para usar `psql` sin contraseña.

Crea **`~/Developer`** junto a Descargas, Documentos e Imágenes, para tus proyectos. En GNOME lleva su propio icono, una carpeta con un martillo al estilo de las carpetas de Adwaita. GNOME guarda el icono de cada carpeta desde la sesión gráfica, así que lo aplica un pequeño ayudante al iniciar sesión, una sola vez por usuario: si borras la carpeta, no vuelve a aparecer.

`npm install -g` y `pnpm add -g` instalan en `~/.local` de tu usuario, sin `sudo`. Así puedes actualizar npm antes de que NodeSource publique la versión nueva (`npm install -g npm@latest`) sin tocar los archivos del paquete `nodejs`, que gestiona `apt`.

Las rutas de Go, Rust y las herramientas de tu usuario se añaden a `~/.bashrc`. Para usarlas sin abrir otra terminal, ejecuta `source ~/.bashrc`.

## Personalización

### Fondo de pantalla Debian Rojo

Con `--fondo`, el script instala el fondo **Debian Rojo** y lo deja como predeterminado del escritorio y de la pantalla de bloqueo. También queda disponible en **Ajustes → Apariencia**, junto a los fondos de Debian, por si eliges otro.

Como los fondos de Debian, no es una sola imagen sino una versión para cada proporción de pantalla, horizontal y vertical. GNOME usa en cada monitor la que mejor encaja, también cuando un monitor está girado. Todas están a la máxima resolución de la imagen original:

| Versión | Proporción | Pantallas |
|---|---|---|
| 7680×4320 | 16:9 (8K) | La mayoría de monitores y televisores (imagen original) |
| 6912×4320 | 16:10 | La del ENVY 16 y monitores como el HP Z24n G3 |
| 5400×4320 | 5:4 | Monitores cuadrados de oficina |
| 7680×3291 | 21:9 | Monitores ultrapanorámicos |
| 2700×4320 | 10:16 vertical | Monitores 16:10 girados, como el HP Z24n G3 en vertical |
| 2430×4320 | 9:16 vertical | Monitores 16:9 girados |
| 2160×4320 | 1:2 vertical | Pantallas verticales más alargadas |

Las horizontales están recortadas desde la derecha, para que la curva se vea completa; las verticales, desde el centro, donde la ola tiene más brillo y se ven las líneas. Las imágenes están en [`Fondo`](Fondo) y se descargan verificadas por SHA-256. Ocupan 8,2 MB en `/usr/share/backgrounds/lpi/debian-rojo`.

```bash
sudo bash lpi-debian13.sh --gnome --fondo
```

## Opciones

| Opción | Efecto |
|---|---|
| `--gnome` | Instala GNOME sin mostrar el menú |
| `--kde` | Instala KDE Plasma sin mostrar el menú |
| `--xfce` | Instala XFCE sin mostrar el menú |
| `--cinnamon` | Instala Cinnamon sin mostrar el menú |
| `--sin-escritorio` | Solo consola, sin escritorio ni Chrome |
| `--con-ssh` | Conserva el servidor SSH y lo permite en el firewall |
| `--extras` | Añade `mesa-utils`, `vulkan-tools`, `vainfo`, `lm-sensors` y `nvtop` |
| `--fondo` | Fondo de pantalla **Debian Rojo** como predeterminado (solo GNOME; ver Personalización) |
| `--simular` | Muestra cada paso sin cambiar nada (no necesita root) |
| `--verificar` | Comprueba el sistema |
| `--forzar` | Continúa aunque el equipo no sea un HP ENVY con NVIDIA |
| `--ayuda` | Muestra la ayuda |

Si se ejecuta por SSH, el script lo detecta y conserva SSH para no cortar la conexión.

## Verificación

`--verificar` revisa el equipo por secciones y termina con un recuento de fallos y avisos:

| Sección | Comprueba |
|---|---|
| Secure Boot y NVIDIA | Secure Boot, clave inscrita, firma del módulo, `nvidia-smi`, ausencia de nouveau, ahorro de energía (RTD3), opciones para Wayland y tipo de sesión |
| Hardware | Gráficos Intel, audio SOF y firmware de los amplificadores Cirrus, audio HDMI de NVIDIA, Bluetooth y cámara |
| Red y seguridad | WiFi, internet, SSH y firewall |
| Sistema | Servicios fallidos, paquetes a medias, actualizaciones de firmware en LVFS, errores de firmware o de firma en el kernel |
| Aplicaciones | Chrome (y que Firefox ya no esté), Claude Code, Antigravity y Codex |
| Desarrollo | Cada herramienta, y que PostgreSQL esté activo solo en `localhost` |

Con `sudo` revisa también el firewall a fondo y los mensajes del kernel.

## Repetir y actualizar

El script se puede ejecutar las veces que quieras. Lo que ya está instalado se detecta y se deja como está; tus ajustes personales de GNOME y tus archivos de configuración se conservan. Al repetirlo:

- Go y Composer se actualizan a su última versión.
- Se aplican las novedades del script. Si vienes de una versión anterior, desinstala lo que ya no forma parte de él (Firefox y `sysstat`) junto con sus dependencias huérfanas, y reconoce los nombres antiguos de sus archivos para no duplicar nada.
- Los cambios de GNOME, como una extensión nueva, se activan al cerrar sesión y volver a entrar.

Para descargar la versión más reciente, repite el mismo comando con `wget -O`. Sin `-O`, wget guarda la versión nueva como `lpi-debian13.sh.1` y conserva la anterior.

## Archivos que modifica

| Archivo | Motivo |
|---|---|
| `/etc/apt/sources.list` o `debian.sources` | Componentes `contrib`, `non-free` y `non-free-firmware` |
| `/etc/apt/sources.list.d/nodesource.sources` | Repositorio de Node.js |
| `/etc/modprobe.d/nvidia-wayland.conf` | Opciones de NVIDIA para Wayland |
| `/usr/share/glib-2.0/schemas/90_lpi.gschema.override` | Valores por defecto de GNOME |
| `/usr/share/backgrounds/lpi/`, `gnome-background-properties/lpi-debian-rojo.xml` y `91_lpi-fondo.gschema.override` | Fondo Debian Rojo (solo con `--fondo`) |
| `/etc/default/grub.d/lpi.cfg` | Tiempo del menú de GRUB |
| `/etc/xdg/mimeapps.list` | Chrome como navegador predeterminado |
| `/etc/sudoers.d/lpi-pwfeedback` | Asteriscos en la contraseña de sudo (validado con `visudo`) |
| `/etc/network/interfaces` | Libera el WiFi para NetworkManager |
| `/etc/X11/default-display-manager` y `display-manager.service` | Pantalla de inicio de sesión del escritorio elegido |
| `/etc/xdg/baloofilerc` | Desactiva Baloo (solo KDE) |
| `/etc/NetworkManager/system-connections/` | Perfil del WiFi |
| `~/.bashrc` | Rutas de las herramientas de tu usuario |
| `~/.npmrc` | Paquetes globales de npm en `~/.local` |
| `~/Developer` | Carpeta para tus proyectos |
| `/usr/share/icons/hicolor/scalable/places/folder-development.svg`, `/usr/local/libexec/lpi-carpeta-developer` y `/etc/xdg/autostart/lpi-carpeta-developer.desktop` | Icono de `~/Developer` (solo GNOME) |
| `~/.config/pnpm/config.yaml` | Comandos globales de pnpm en `~/.local/bin` |

Antes de cambiar los repositorios de Debian e `interfaces`, se guarda una copia en `/var/backups/lpi`. El registro completo de cada ejecución queda en `/var/log/lpi.log`.

## Solución de problemas

**La pantalla azul no apareció o se pasó sin elegir nada.** Vuelve a ejecutar el script y reinicia: la clave queda de nuevo en cola.

**Pantalla negra después de reiniciar.** Cambia a una consola con `Ctrl+Alt+F3`, inicia sesión y quita las opciones de NVIDIA para Wayland:

```bash
sudo rm /etc/modprobe.d/nvidia-wayland.conf
sudo update-initramfs -u -k all
sudo reboot
```

**El módulo de NVIDIA no está firmado con la clave.** `--verificar` muestra el comando exacto para volver a firmarlo.

**El equipo no suspende.** Alguna aplicación lo está impidiendo; lo más habitual es una pestaña de Chrome reproduciendo audio o vídeo, aunque su ventana no esté a la vista. `systemd-inhibit --list` muestra quién bloquea la suspensión.

**No sale sonido por el monitor externo.** El audio HDMI de NVIDIA solo funciona si el monitor tiene altavoces o salida de audio y lo anuncia en su EDID. `--verificar` muestra qué monitor recibe audio; los de oficina sin altavoces, como el HP Z24n G3, no lo anuncian.

**`~/Developer` no muestra su icono.** Archivos (Nautilus) guarda en memoria la información de las carpetas y queda en segundo plano aunque cierres sus ventanas. Ciérralo del todo con `nautilus -q` y vuelve a abrirlo.

**Un componente no se pudo descargar.** Si Chrome, Go, Node.js, pnpm, Composer u otra herramienta no responden, el script avisa y sigue con el resto. Basta con repetirlo más tarde.

## Actualizar firmware

`--verificar` avisa cuando LVFS publica firmware nuevo para algún componente del equipo. Para revisarlo e instalarlo:

```bash
fwupdmgr get-updates      # qué hay disponible
sudo fwupdmgr update      # instalarlo (con el cargador conectado)
```

Hoy LVFS no tiene firmware para este modelo ni para su SSD: HP distribuye las actualizaciones de BIOS de la serie ENVY con sus herramientas de Windows. fwupd queda instalado por si eso cambia.

## Problemas conocidos

**"Capacidad del disco" aparece como `(null)` en Ajustes → Acerca de.** El SSD SK hynix PC801 no informa su capacidad total (`TNVMCAP = 0`) y udisks2 2.10, la versión de Debian 13, toma el tamaño de ese campo. Se corrige en udisks2 2.12, que llegará con Debian 14. El disco funciona con normalidad y `--verificar` avisa cuando la versión corregida esté disponible.

**Suspensión *deep* (S3): no usar.** El equipo la anuncia, pero al despertar queda en pantalla negra y solo responde a un apagado forzado. Por eso el script mantiene la suspensión de serie (`s2idle`), probada en este equipo: al despertar vuelven NVIDIA, el WiFi, el sonido y las dos pantallas con su escala.

**Sin hibernación con Secure Boot.** Con Secure Boot activo, el kernel de Debian entra en modo *lockdown*, que bloquea la hibernación. El script no la configura.

## Importante

- No borres `/var/lib/dkms/mok.key` ni `/var/lib/dkms/mok.pub`: firman el driver de NVIDIA en cada kernel nuevo.
- La copia de `interfaces` en `/var/backups/lpi` contiene la clave del WiFi. Bórrala cuando todo funcione; `--verificar` lo recuerda.
- El script no contiene claves ni datos personales.

## Estado

Probado en un HP ENVY 16-h1xxx (Intel Core i9-13900H, RTX 4060) con GNOME, con `--verificar` en **0 fallos y 0 avisos**.

| Parte | Cómo se probó |
|---|---|
| Base: repositorios, firmware, NVIDIA con Secure Boot, GNOME, Chrome, herramientas de IA, firewall y WiFi | Desde una instalación *netinst* de Debian 13 |
| Wayland con escala por pantalla, ajustes de GNOME, iconos de bandeja, fuentes, herramientas de desarrollo, fwupd, Chrome como único navegador, asteriscos de sudo y arranque rápido | Repitiendo el script sobre ese mismo sistema |
| Audio HDMI de NVIDIA y ahorro de energía RTD3 | `--verificar` sobre el equipo, con el monitor HP Z24n G3 (sin altavoces) |
| npm y pnpm sin `sudo` | `npm install -g npm@latest`, y pnpm instalado con el npm 11 de NodeSource y con npm 12; `pnpm add -g` y `pnpm remove -g` probados |
| Carpeta `~/Developer` con icono | El martillo se ve en Archivos tras asignar el icono por su ruta (por nombre, Nautilus no lo muestra); el ayudante, probado con una carpeta temporal (aplica el icono una vez y no recrea la carpeta si se borra) |
| Fondo Debian Rojo | Descarga y verificación SHA-256 desde GitHub con rutas de prueba; instalado en el sistema y comprobado en la pantalla del equipo y en el monitor en horizontal y en vertical |
| Suspensión `s2idle` | Suspender y despertar: vuelven NVIDIA, el WiFi, el sonido y las dos pantallas |
| KDE Plasma, XFCE y Cinnamon | Listas de paquetes comprobadas con `apt`; aún no instalados en el equipo |
