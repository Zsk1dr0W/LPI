#!/usr/bin/env bash
#
# lpi-debian13.sh - LPI (Linux Post Install) para Debian 13 (Trixie)
#                   Prepara un Debian 13 mínimo en un HP ENVY 16
#                   (Intel 13.ª gen + Iris Xe + NVIDIA RTX + Cirrus CS35L41)
#                   con el driver privativo de NVIDIA y Secure Boot activo.
#
# Uso (desde tty1, tras una instalación mínima con internet):
#   wget -O lpi-debian13.sh https://raw.githubusercontent.com/Zsk1dr0W/LPI/main/Debian/13/lpi-debian13.sh
#   sudo bash lpi-debian13.sh                   Instala todo; pregunta qué escritorio
#   sudo bash lpi-debian13.sh --verificar       Comprueba todo tras reiniciar
#
# Opciones:
#   Sin ninguna de las cinco siguientes, muestra un menú para elegir escritorio.
#   --gnome            Escritorio GNOME mínimo
#   --kde              Escritorio KDE Plasma mínimo
#   --xfce             Escritorio XFCE mínimo
#   --cinnamon         Escritorio Cinnamon mínimo
#   --sin-escritorio   Solo consola (tampoco instala Chrome)
#   --con-ssh          Conserva el servidor SSH y lo permite en el firewall
#   --extras           Añade mesa-utils, vulkan-tools, vainfo, lm-sensors, nvtop
#   --fondo            Fondo de pantalla Debian Rojo como predeterminado (GNOME)
#   --simular          Muestra lo que haría, sin cambiar nada (no necesita root)
#   --forzar           Continúa aunque el equipo no sea un HP ENVY con NVIDIA
#   --ayuda            Muestra esta ayuda
#
# Instala también Go, Rust, PHP, Composer, uv, Node.js, pnpm y PostgreSQL.
# Se puede ejecutar varias veces. No contiene claves ni datos personales.

set -Eeuo pipefail
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
export LC_ALL=C.UTF-8

ESCRITORIO=""       # vacío: se pregunta con un menú
CON_SSH=0
EXTRAS=0
FONDO=0
SIMULAR=0
FORZAR=0
MODO=instalar

DIR_RESPALDO=/var/backups/lpi
DIR_RESPALDO_ANTIGUO=/var/backups/envy16-debian   # versiones anteriores del script
REGISTRO=/var/log/lpi.log
MOK_CLAVE=/var/lib/dkms/mok.key
MOK_CERT=/var/lib/dkms/mok.pub
INTERFACES=/etc/network/interfaces
DIR_NM=/etc/NetworkManager/system-connections
COMPONENTES="main contrib non-free non-free-firmware"
CHROME_URL=https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
# comando|instalador oficial (se instalan en ~/.local/bin del usuario)
CLI_IA=(
  "claude|https://claude.ai/install.sh"
  "agy|https://antigravity.google/cli/install.sh"
  "codex|https://chatgpt.com/codex/install.sh"
)

PKG_BASE=(
  sudo ca-certificates curl git gh pciutils usbutils rfkill
  linux-image-amd64 linux-headers-amd64 build-essential dkms
  mokutil openssl shim-signed grub-efi-amd64-signed
  intel-microcode firmware-iwlwifi firmware-intel-graphics firmware-intel-misc
  firmware-misc-nonfree firmware-cirrus firmware-sof-signed
  network-manager wpasupplicant bluez
  pipewire-audio wireplumber alsa-utils libspa-0.2-bluetooth
  mesa-vulkan-drivers intel-media-va-driver-non-free
  thermald power-profiles-daemon ufw
)
PKG_NVIDIA=(nvidia-driver nvidia-kernel-dkms nvidia-smi nvidia-settings
  nvidia-persistenced firmware-nvidia-gsp)
PKG_EXTRAS=(mesa-utils vulkan-tools vainfo lm-sensors nvtop)
# Escritorios mínimos, sin "recomendados": no entran juegos, mapas, tiempo,
# suites ni widgets. GNOME es la referencia (lista probada en el ENVY 16); los
# demás llevan el equivalente de cada aplicación suya y nada más.
PKG_GNOME=(
  gdm3 gnome-shell gnome-session gnome-session-xsession xserver-xorg
  gnome-control-center gnome-keyring libpam-gnome-keyring
  gnome-terminal nautilus gnome-text-editor gnome-system-monitor
  gnome-disk-utility gnome-calculator gnome-snapshot loupe evince
  gvfs-backends gvfs-fuse xdg-desktop-portal-gnome xdg-user-dirs-gtk
  switcheroo-control cups libcanberra-pulse gstreamer1.0-plugins-good
  gstreamer1.0-libav gstreamer1.0-pipewire
  fonts-noto-core fonts-noto-color-emoji
)
# Lo que GNOME trae en su lista y comparten los demás escritorios.
PKG_ESCRITORIO_COMUN=(
  xserver-xorg switcheroo-control cups gstreamer1.0-plugins-good
  gstreamer1.0-libav
  fonts-noto-core fonts-noto-color-emoji
)
PKG_KDE=(
  sddm sddm-theme-breeze plasma-desktop plasma-workspace plasma-nm plasma-pa
  powerdevil bluedevil kscreen kde-config-gtk-style kde-config-sddm
  polkit-kde-agent-1 xdg-desktop-portal-kde print-manager
  konsole dolphin kate plasma-systemmonitor partitionmanager kcalc kamoso
  gwenview okular kde-spectacle ark
)
PKG_XFCE=(
  lightdm lightdm-gtk-greeter xfce4 xfce4-power-manager xfce4-notifyd
  network-manager-gnome blueman pavucontrol mate-polkit gnome-keyring
  libpam-gnome-keyring gvfs-backends gvfs-fuse xdg-desktop-portal-gtk
  xdg-user-dirs-gtk thunar-volman system-config-printer
  xfce4-terminal mousepad xfce4-taskmanager gnome-disk-utility
  gnome-calculator gnome-snapshot ristretto atril xfce4-screenshooter
  xarchiver thunar-archive-plugin
)
PKG_CINNAMON=(
  lightdm slick-greeter cinnamon-core cinnamon-l10n network-manager-gnome
  blueman gnome-keyring libpam-gnome-keyring gvfs-backends gvfs-fuse
  xdg-desktop-portal-gtk xdg-user-dirs-gtk system-config-printer
  gnome-terminal gnome-text-editor gnome-system-monitor gnome-disk-utility
  gnome-calculator gnome-snapshot loupe evince gnome-screenshot
  file-roller nemo-fileroller
)

# ---------------------------------------------------------------- utilidades

titulo() { printf '\n\033[1;34m== %s\033[0m\n' "$*"; }
ok()     { printf '  \033[32m[ OK ]\033[0m %s\n' "$*"; }
aviso()  { printf '  \033[33m[AVISO]\033[0m %s\n' "$*"; }
fallo()  { printf '  \033[31m[FALLO]\033[0m %s\n' "$*"; }
morir()  { fallo "$*" >&2; exit 1; }

# Ejecuta un comando, o solo lo muestra con --simular.
ejecutar() {
  if ((SIMULAR)); then printf '  [simular] %s\n' "$*"; else "$@"; fi
}

ayuda() { sed -n '3,/^# Se puede/{s/^# \{0,1\}//;p}' "${BASH_SOURCE[0]}"; }

apt_instalar() {
  ejecutar env DEBIAN_FRONTEND=noninteractive apt-get install -y \
    -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@"
}

# Desinstala paquetes y las dependencias que quedan huérfanas por ello.
purgar() {
  ejecutar env DEBIAN_FRONTEND=noninteractive apt-get purge -y "$@"
  ejecutar env DEBIAN_FRONTEND=noninteractive apt-get autoremove --purge -y
}

respaldar() {
  local origen=$1
  [[ -e $origen ]] || return 0
  ejecutar install -d -m 700 "$DIR_RESPALDO"
  ejecutar cp -a "$origen" "$DIR_RESPALDO/$(basename "$origen").$(date +%Y%m%d-%H%M%S)"
}

hay_nvidia() {
  local d
  for d in /sys/bus/pci/devices/*; do
    [[ $(<"$d/vendor") == 0x10de && $(<"$d/class") == 0x03* ]] && return 0
  done
  return 1
}

# ¿Se está ejecutando dentro de una sesión SSH? (sudo borra SSH_CONNECTION)
en_sesion_ssh() {
  local pid=$$ nombre
  while [[ $pid =~ ^[0-9]+$ ]] && ((pid > 1)); do
    nombre=$(ps -o comm= -p "$pid" 2>/dev/null || true)
    [[ $nombre == sshd* ]] && return 0
    pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ' || true)
  done
  return 1
}

# --------------------------------------------------------- repositorios APT

# Corrige sources.list: todos los componentes en las líneas de Debian y sin
# cdrom. No toca comentarios ni repositorios de terceros.
corregir_sources_list() {
  sed -E -i \
    -e 's/^([[:space:]]*deb(-src)?[[:space:]]+(\[[^]]*\][[:space:]]+)?cdrom:)/#\1/' \
    -e "s#^([[:space:]]*deb(-src)?[[:space:]]+(\[[^]]*\][[:space:]]+)?https?://[^[:space:]]*debian\.org/[^[:space:]]*[[:space:]]+[^[:space:]]+)[[:space:]].*\$#\1 ${COMPONENTES}#" \
    "$1"
}

paso_repositorios() {
  titulo "Repositorios (contrib, non-free, non-free-firmware)"
  local lista=/etc/apt/sources.list deb822=/etc/apt/sources.list.d/debian.sources
  local hecho=0 copia
  if [[ -f $lista ]] && grep -qE '^[[:space:]]*deb.*debian\.org' "$lista"; then
    copia=$(mktemp)
    cp "$lista" "$copia"
    corregir_sources_list "$copia"
    if cmp -s "$lista" "$copia"; then
      ok "$lista ya es correcto"
    else
      respaldar "$lista"
      ejecutar install -m 644 "$copia" "$lista"
      ok "$lista corregido"
    fi
    rm -f "$copia"
    hecho=1
  fi
  if [[ -f $deb822 ]]; then
    respaldar "$deb822"
    ejecutar sed -E -i "s/^Components:.*/Components: ${COMPONENTES}/" "$deb822"
    ok "$deb822 revisado"
    hecho=1
  fi
  ((hecho)) || morir "No encuentro los repositorios de Debian en /etc/apt"

  ejecutar apt-get update
  # --with-new-pkgs permite que entre un kernel nuevo
  ejecutar env DEBIAN_FRONTEND=noninteractive apt-get upgrade -y --with-new-pkgs \
    -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold
}

# ----------------------------------------------------------------- firmware

# fwupd consulta LVFS cada hora; nunca instala nada por su cuenta. El paquete
# firmado permite actualizar firmware UEFI con Secure Boot activo.
PKG_FIRMWARE=(fwupd fwupd-amd64-signed udisks2)

paso_firmware() {
  titulo "Actualizaciones de firmware (fwupd y LVFS)"
  apt_instalar --no-install-recommends "${PKG_FIRMWARE[@]}"
  ejecutar systemctl enable --now fwupd-refresh.timer
  if ((SIMULAR)); then echo "  [simular] fwupdmgr refresh"; return; fi
  if fwupdmgr refresh --force >/dev/null 2>&1; then
    ok "Catálogo de LVFS descargado; se revisa cada hora"
  else
    aviso "No se pudo consultar LVFS ahora; el temporizador lo intentará cada hora"
  fi
}

# ------------------------------------------------------ NVIDIA + Secure Boot

huella_cert() {
  openssl x509 -inform DER -in "$1" -noout -fingerprint -sha1 |
    sed 's/.*=//' | tr 'A-F' 'a-f'
}
clave_inscrita()  { mokutil --list-enrolled 2>/dev/null | grep -i "$(huella_cert "$1")" >/dev/null; }
clave_pendiente() { mokutil --list-new 2>/dev/null | grep -i "$(huella_cert "$1")" >/dev/null; }

# Compara la firma del módulo con el certificado. El NOMBRE de la clave no
# sirve: todas las que genera DKMS se llaman "DKMS module signing key".
modulo_firmado_con() {
  local modulo=$1 cert=$2 a b
  a=$(modinfo -F sig_key "$modulo" 2>/dev/null | tr -d ':\n' | tr 'a-f' 'A-F' | sed 's/^0*//')
  b=$(openssl x509 -inform DER -in "$cert" -noout -serial | sed 's/.*=//; s/^0*//')
  [[ -n $a && $a == "$b" ]]
}

# Sin estas opciones GDM desactiva Wayland (sus reglas udev lo exigen) y GNOME
# queda en X11, con una sola escala para todas las pantallas. En Debian los
# módulos se llaman nvidia-current*. La memoria de vídeo se guarda en
# /var/tmp al suspender: /tmp es RAM en Debian 13.
NVIDIA_OPCIONES=/etc/modprobe.d/nvidia-wayland.conf
NVIDIA_OPCIONES_TEXTO="# LPI: Wayland con NVIDIA (escala propia para cada pantalla)
options nvidia-current-drm modeset=1
options nvidia-current NVreg_PreserveVideoMemoryAllocations=1 NVreg_TemporaryFilePath=/var/tmp
"

modulo_nvidia() { # ruta del módulo principal para el kernel $1
  find "/lib/modules/$1/updates" -name 'nvidia-current.ko*' -print -quit 2>/dev/null || true
}

paso_nvidia() {
  titulo "Driver NVIDIA (DKMS lo compila y lo firma solo)"
  # La clave tiene que existir ANTES de compilar para firmar con ella.
  if [[ -e $MOK_CERT ]]; then
    ok "Se reutiliza la clave de firma existente ($MOK_CERT)"
  else
    ejecutar dkms generate_mok
  fi
  apt_instalar "${PKG_NVIDIA[@]}"

  local k mod fallos=0
  for k in /lib/modules/*; do
    [[ -d $k/build ]] || continue   # sin cabeceras no se puede compilar
    k=${k##*/}
    ejecutar dkms autoinstall -k "$k" || true
    ((SIMULAR)) && continue
    mod=$(modulo_nvidia "$k")
    if [[ -z $mod ]]; then
      fallo "No se compiló NVIDIA para $k. Revisa /var/lib/dkms/nvidia-current/*/build/make.log"
      fallos=1
    elif ! modulo_firmado_con "$mod" "$MOK_CERT"; then
      fallo "El módulo de $k no está firmado con $MOK_CERT"
      fallos=1
    else
      ok "Módulo compilado y firmado para $k"
    fi
  done
  ((fallos == 0)) || morir "NVIDIA no quedó bien instalado; no sigo."
  if ((SIMULAR)); then
    echo "  [simular] escribir $NVIDIA_OPCIONES (modeset y memoria de vídeo)"
  else
    printf '%s' "$NVIDIA_OPCIONES_TEXTO" >"$NVIDIA_OPCIONES"
    chmod 644 "$NVIDIA_OPCIONES"
    ok "Opciones de NVIDIA para Wayland en $NVIDIA_OPCIONES"
  fi
  # GDM también exige estos servicios para ofrecer Wayland
  ejecutar systemctl enable nvidia-suspend.service nvidia-hibernate.service nvidia-resume.service
  ejecutar update-initramfs -u -k all
}

paso_mok() {
  titulo "Inscribir la clave en la UEFI (Secure Boot)"
  if ((SIMULAR)) && [[ ! -r $MOK_CERT ]]; then
    echo "  [simular] mokutil --import $MOK_CERT"; return
  fi
  if clave_inscrita "$MOK_CERT"; then ok "La clave ya está inscrita"; return; fi
  if clave_pendiente "$MOK_CERT"; then
    aviso "La clave ya está en cola: falta aceptarla en la pantalla azul al reiniciar"
    MOK_PENDIENTE=1; return
  fi
  cat <<'EOF'

  Ahora te pedirá inventar una contraseña temporal (8 caracteres o más).
  Usa SOLO letras y números: la pantalla azul suele usar teclado inglés y
  los símbolos o la ñ no coinciden. No es la contraseña de tu usuario.

EOF
  local intento
  for intento in 1 2 3; do
    if ((SIMULAR)); then echo "  [simular] mokutil --import $MOK_CERT"; break; fi
    if mokutil --import "$MOK_CERT" </dev/tty >/dev/tty 2>&1 && clave_pendiente "$MOK_CERT"; then
      ok "Clave en cola"; break
    fi
    ((intento < 3)) || morir "No se pudo registrar. Repite: sudo mokutil --import $MOK_CERT"
    aviso "No quedó registrada; inténtalo otra vez"
  done
  MOK_PENDIENTE=1
}

# --------------------------------------------------------------- escritorio

# Menú para elegir escritorio. Lee de /dev/tty, así funciona aunque la salida
# vaya al registro. Sin terminal (ejecución desatendida) se queda con GNOME.
elegir_escritorio() {
  [[ -z $ESCRITORIO ]] || return 0
  if ! { : </dev/tty >/dev/tty; } 2>/dev/null; then
    ESCRITORIO=gnome
    aviso "Sin terminal para preguntar: se instala GNOME (usa --kde, --xfce...)"
    return
  fi
  local resp
  while true; do
    cat >/dev/tty <<'EOF'

  ¿Qué escritorio quieres instalar?
    1) GNOME          moderno, Wayland
    2) KDE Plasma     muy configurable, estilo Windows
    3) XFCE           ligero y clásico (X11)
    4) Cinnamon       clásico y cómodo, estilo Linux Mint (X11)
    5) Ninguno        solo consola (tampoco instala Chrome)

EOF
    read -r -p "  Elige 1-5 [1]: " resp </dev/tty >/dev/tty 2>&1 || resp=1
    case ${resp:-1} in
      1) ESCRITORIO=gnome ;;
      2) ESCRITORIO=kde ;;
      3) ESCRITORIO=xfce ;;
      4) ESCRITORIO=cinnamon ;;
      5) ESCRITORIO=no ;;
      *) echo "  Opción no válida" >/dev/tty; continue ;;
    esac
    break
  done
}

# Si ya había otro escritorio, deja como gestor de inicio de sesión el del
# escritorio recién elegido (apt en modo no interactivo conserva el anterior).
# Igual que los paquetes de Debian: display-manager.service enlaza al servicio
# del gestor (gdm3, sddm y lightdm no se habilitan con systemctl enable).
fijar_gestor_sesion() { # gdm3 | sddm | lightdm
  local dm=$1 enlace=/etc/systemd/system/display-manager.service
  local servicio=/lib/systemd/system/$1.service
  if [[ $(readlink "$enlace" 2>/dev/null) == "$servicio" &&
    $(cat /etc/X11/default-display-manager 2>/dev/null) == "/usr/sbin/$dm" ]]; then
    ok "Pantalla de inicio de sesión: $dm"; return
  fi
  ejecutar sh -c "echo /usr/sbin/$dm >/etc/X11/default-display-manager"
  ejecutar sh -c "echo '$dm shared/default-x-display-manager select $dm' | debconf-set-selections"
  if [[ $(readlink "$enlace" 2>/dev/null) == /dev/null ]]; then
    aviso "display-manager.service está enmascarado; no lo toco"
  else
    ejecutar ln -sf "$servicio" "$enlace"
    ejecutar systemctl daemon-reload
  fi
  ok "Pantalla de inicio de sesión: $dm"
}

# Baloo (indexador de archivos de KDE) es dependencia de Dolphin: no se puede
# quitar, pero se apaga para todos los usuarios y no consume CPU ni disco.
desactivar_baloo() {
  ejecutar install -d -m 755 /etc/xdg
  ejecutar sh -c 'printf "[Basic Settings]\nIndexing-Enabled=false\n" >/etc/xdg/baloofilerc'
  ok "Indexador de archivos (Baloo) desactivado"
}

paso_escritorio() {
  case $ESCRITORIO in
    no) titulo "Escritorio: ninguno"; return ;;
    gnome)    titulo "Escritorio GNOME mínimo"
              apt_instalar --no-install-recommends "${PKG_GNOME[@]}"
              fijar_gestor_sesion gdm3 ;;
    kde)      titulo "Escritorio KDE Plasma mínimo"
              apt_instalar --no-install-recommends "${PKG_KDE[@]}" "${PKG_ESCRITORIO_COMUN[@]}"
              fijar_gestor_sesion sddm
              desactivar_baloo ;;
    xfce)     titulo "Escritorio XFCE mínimo"
              apt_instalar --no-install-recommends "${PKG_XFCE[@]}" "${PKG_ESCRITORIO_COMUN[@]}"
              fijar_gestor_sesion lightdm ;;
    cinnamon) titulo "Escritorio Cinnamon mínimo"
              apt_instalar --no-install-recommends "${PKG_CINNAMON[@]}" "${PKG_ESCRITORIO_COMUN[@]}"
              fijar_gestor_sesion lightdm ;;
  esac
  ejecutar systemctl set-default graphical.target
}

# ----------------------------------------------------------- ajustes GNOME

# Valores por defecto de GNOME para todos los usuarios. Cada uno puede
# cambiarlos después en Ajustes o con gsettings; no pisan lo ya personalizado.
GNOME_OVERRIDE=/usr/share/glib-2.0/schemas/90_lpi.gschema.override
GNOME_OVERRIDE_ANTIGUO=/usr/share/glib-2.0/schemas/90_envy16-debian.gschema.override
GNOME_AJUSTES="[org.gnome.desktop.interface]
color-scheme='prefer-dark'
monospace-font-name='JetBrains Mono 11'

[org.gnome.desktop.wm.preferences]
button-layout='appmenu:minimize,maximize,close'

[org.gnome.shell]
enabled-extensions=['ubuntu-appindicators@ubuntu.com']
"
# Iconos de bandeja en la barra superior (Discord, Dropbox, VPN...)
PKG_GNOME_EXTRA=(gnome-shell-extension-appindicator)

paso_ajustes_gnome() {
  [[ $ESCRITORIO == gnome ]] || return 0
  titulo "Ajustes de GNOME"
  apt_instalar --no-install-recommends "${PKG_GNOME_EXTRA[@]}"
  if ((SIMULAR)); then
    echo "  [simular] escribir $GNOME_OVERRIDE:"
    printf '%s' "$GNOME_AJUSTES" | sed 's/^/      /'
    echo "  [simular] glib-compile-schemas /usr/share/glib-2.0/schemas"
    return
  fi
  rm -f "$GNOME_OVERRIDE_ANTIGUO"   # nombre usado por versiones anteriores
  printf '%s' "$GNOME_AJUSTES" >"$GNOME_OVERRIDE"
  chmod 644 "$GNOME_OVERRIDE"
  glib-compile-schemas /usr/share/glib-2.0/schemas
  ok "Tema oscuro, botones de ventana, JetBrains Mono e iconos de bandeja"
}

# ------------------------------------------------- fondo de pantalla

# Fondo Debian Rojo: una versión por proporción de pantalla, horizontal y
# vertical, a la máxima resolución de la imagen original. GNOME elige en cada
# monitor la que mejor encaja, también si está girado.
FONDO_NOMBRE="Debian Rojo"
FONDO_URL=https://raw.githubusercontent.com/Zsk1dr0W/LPI/main/Debian/13/Fondo
FONDO_DIR=/usr/share/backgrounds/lpi/debian-rojo
FONDO_LISTA=/usr/share/gnome-background-properties/lpi-debian-rojo.xml
FONDO_OVERRIDE=/usr/share/glib-2.0/schemas/91_lpi-fondo.gschema.override
FONDO_IMAGENES=(   # tamaño  sha256 (verticales y horizontales)
  "2160x4320 bb13ea1d90d2cfcb76cf56d27fc2299d1be00123d29555930d7d565f826f01d5"
  "2430x4320 2ece7a0930c3e69fb0b26c635abf63026f4b425ef5e7b3b93093543ea69bdcdd"
  "2700x4320 c1a7d6590738edd2fef2053cce913307ecf247c9a21f7ab1af7fa313aca5e699"
  "5400x4320 99e84ab0e24c98cdac5befd17a5bef32378acdf101633febfb6ab5e189562df7"
  "6912x4320 b13ab1312feb999a3e69f86f78836fb06b89d5775a9ed82564051d9979d87227"
  "7680x3291 4cee148cfd94dbe93bd4a2964a78694a5ec47b7f4b9e75d2e6ec514a618b5f48"
  "7680x4320 7760d0d7743f02223f1a351259bd4d3e0e18dd18adaf5ac1b89d71193cadb5ab"
)

paso_fondo() {
  ((FONDO)) || return 0
  if [[ $ESCRITORIO != gnome ]]; then aviso "--fondo solo se aplica con GNOME"; return 0; fi
  titulo "Fondo de pantalla $FONDO_NOMBRE"
  if ((SIMULAR)); then
    echo "  [simular] descargar ${#FONDO_IMAGENES[@]} imágenes en $FONDO_DIR, verificar SHA-256"
    echo "  [simular] escribir $FONDO_DIR/gnome-background.xml, $FONDO_LISTA y $FONDO_OVERRIDE"
    return
  fi
  local e t suma dir xml tamanos=""
  dir=$(mktemp -d)
  install -d -m 755 "$FONDO_DIR/images"
  for e in "${FONDO_IMAGENES[@]}"; do
    t=${e%% *}; suma=${e#* }
    if echo "$suma  $FONDO_DIR/images/$t.jpg" | sha256sum -c --quiet &>/dev/null; then :
    elif descargar "$FONDO_URL/$t.jpg" "$dir/$t.jpg" &&
         echo "$suma  $dir/$t.jpg" | sha256sum -c --quiet; then
      install -m 644 "$dir/$t.jpg" "$FONDO_DIR/images/$t.jpg"
    else
      rm -rf "$dir"; aviso "No se pudo descargar el fondo ($t); se mantiene el de Debian"; return 0
    fi
    tamanos+="      <size width=\"${t%x*}\" height=\"${t#*x}\">$FONDO_DIR/images/$t.jpg</size>"$'\n'
  done
  rm -rf "$dir"
  xml="$FONDO_DIR/gnome-background.xml"
  printf '<background>\n  <static>\n    <duration>8640000.0</duration>\n    <file>\n%s    </file>\n  </static>\n</background>\n' "$tamanos" >"$xml"
  cat >"$FONDO_LISTA" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE wallpapers SYSTEM "gnome-wp-list.dtd">
<wallpapers>
  <wallpaper>
    <name>$FONDO_NOMBRE</name>
    <filename>$xml</filename>
    <filename-dark>$xml</filename-dark>
    <options>zoom</options>
    <pcolor>#4a0a26</pcolor>
    <scolor>#12020a</scolor>
  </wallpaper>
</wallpapers>
EOF
  printf '[org.gnome.desktop.background]\npicture-uri=%s\npicture-uri-dark=%s\n\n[org.gnome.desktop.screensaver]\npicture-uri=%s\n' \
    "'file://$xml'" "'file://$xml'" "'file://$xml'" >"$FONDO_OVERRIDE"
  chmod 644 "$xml" "$FONDO_LISTA" "$FONDO_OVERRIDE"
  glib-compile-schemas /usr/share/glib-2.0/schemas
  ok "$FONDO_NOMBRE instalado y predeterminado (también en Ajustes > Apariencia)"
}

# ------------------------------------------------- fuentes y arranque

# Fuentes de programación con ligaduras, para terminal y editor.
PKG_FUENTES_CODIGO=(fonts-jetbrains-mono fonts-firacode)

paso_fuentes() {
  [[ $ESCRITORIO != no ]] || return 0
  titulo "Fuentes de programación (JetBrains Mono y Fira Code)"
  apt_instalar --no-install-recommends "${PKG_FUENTES_CODIGO[@]}"
}

# GRUB: menú oculto 1 s (Esc lo muestra). Archivo propio en grub.d: no se
# toca /etc/default/grub. La suspensión se deja en s2idle: con "deep" (S3)
# el ENVY 16 se queda en pantalla negra al despertar.
GRUB_LPI=/etc/default/grub.d/lpi.cfg
GRUB_LPI_TEXTO='# LPI: arranque rápido
GRUB_TIMEOUT=1
GRUB_TIMEOUT_STYLE=hidden
'

paso_arranque() {
  titulo "Arranque rápido"
  if [[ -f $GRUB_LPI ]] && [[ $(<"$GRUB_LPI") == "${GRUB_LPI_TEXTO%$'\n'}" ]]; then
    ok "GRUB ya está ajustado"; return
  fi
  if ((SIMULAR)); then echo "  [simular] escribir $GRUB_LPI y update-grub"; return; fi
  install -d -m 755 "${GRUB_LPI%/*}"
  printf '%s' "$GRUB_LPI_TEXTO" >"$GRUB_LPI"
  chmod 644 "$GRUB_LPI"
  update-grub
  ok "Menú de GRUB en 1 s (Esc para verlo)"
}

# ------------------------------------------------------------ Google Chrome

# El .deb oficial configura también el repositorio de Google, así que después
# Chrome se actualiza con apt como el resto del sistema.
descargar_chrome() { # archivo de destino
  descargar "$CHROME_URL" "$1" &&
    [[ $(dpkg-deb -f "$1" Package 2>/dev/null) == google-chrome-stable ]]
}

# Chrome es el único navegador y el predeterminado. Este archivo es el valor
# de partida para todos los usuarios; la elección de cada uno manda.
MIMEAPPS=/etc/xdg/mimeapps.list
MIMEAPPS_TEXTO='[Default Applications]
text/html=google-chrome.desktop
application/xhtml+xml=google-chrome.desktop
x-scheme-handler/http=google-chrome.desktop
x-scheme-handler/https=google-chrome.desktop
x-scheme-handler/about=google-chrome.desktop
x-scheme-handler/unknown=google-chrome.desktop
'
PKG_FIREFOX=(firefox-esr firefox-esr-l10n-es-es)

instalado() { dpkg-query -W -f='${Status}' "$1" 2>/dev/null | grep -q 'ok installed'; }

paso_chrome() {
  [[ $ESCRITORIO != no ]] || return 0
  titulo "Google Chrome (navegador predeterminado)"
  apt_instalar fonts-liberation   # fuentes que Chrome necesita
  if instalado google-chrome-stable; then
    ok "Chrome ya está instalado"
  elif ((SIMULAR)); then
    echo "  [simular] descargar e instalar $CHROME_URL"
  else
    local dir
    dir=$(mktemp -d)
    chmod 755 "$dir"                # apt lee el archivo con el usuario _apt
    # Si Google no responde, el resto de la instalación debe continuar.
    if descargar_chrome "$dir/chrome.deb" && apt_instalar "$dir/chrome.deb"; then
      ok "Chrome instalado"
    else
      aviso "No se pudo instalar Chrome; se instala Firefox para no quedar sin navegador"
      apt_instalar --no-install-recommends "${PKG_FIREFOX[@]}" || true
    fi
    rm -rf "$dir"
  fi
  if ((SIMULAR)); then
    echo "  [simular] Chrome como navegador predeterminado ($MIMEAPPS) y quitar Firefox"; return
  fi
  instalado google-chrome-stable || return 0
  printf '%s' "$MIMEAPPS_TEXTO" >"$MIMEAPPS"
  chmod 644 "$MIMEAPPS"
  update-alternatives --set x-www-browser /usr/bin/google-chrome-stable >/dev/null 2>&1 || true
  update-alternatives --set gnome-www-browser /usr/bin/google-chrome-stable >/dev/null 2>&1 || true
  ok "Chrome es el navegador predeterminado"
  # Versiones anteriores del script instalaban Firefox; con Chrome ya no hace falta.
  if instalado firefox-esr; then
    purgar "${PKG_FIREFOX[@]}"
    ok "Firefox desinstalado (tus perfiles en ~/.mozilla no se tocan)"
  fi
}

# ----------------------------------------- Claude Code, Antigravity y Codex

# Usuario real al que instalar las herramientas: quien usó sudo o, si se entró
# con "su -", el único usuario normal del equipo.
usuario_real() {
  if [[ -n ${SUDO_USER:-} && $SUDO_USER != root ]]; then echo "$SUDO_USER"; return; fi
  if ((EUID != 0)); then id -un; return; fi
  getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 {n++; u = $1} END {if (n == 1) print u}'
}

# Ejecuta un comando como el usuario $1, con su HOME y un entorno limpio.
como_usuario() {
  local u=$1 casa shell
  shift
  casa=$(getent passwd "$u" | cut -d: -f6)
  shell=$(getent passwd "$u" | cut -d: -f7)
  (cd / && runuser -u "$u" -- env -i HOME="$casa" USER="$u" LOGNAME="$u" SHELL="$shell" \
    TERM="${TERM:-linux}" LANG=C.UTF-8 PATH="$casa/.local/bin:$casa/.cargo/bin:/usr/local/bin:/usr/bin:/bin" \
    CODEX_NON_INTERACTIVE=1 UV_NO_MODIFY_PATH=1 "$@" </dev/null)
}

# Deja ~/.local/bin en el PATH de las terminales nuevas, sin repetir la línea.
# shellcheck disable=SC2016
PATH_BASHRC='mkdir -p "$HOME/.local/bin"
grep -qsE "^[^#]*PATH=.*\.local/bin" "$HOME/.bashrc" ||
  printf "\n%s\n" "export PATH=\"\$HOME/.local/bin:\$PATH\"" >>"$HOME/.bashrc"'

# Instala para el usuario $1, con el instalador oficial $3, el programa que
# queda en $HOME/$2. $4 son los argumentos del instalador. Si ya existe, nada.
instalar_para_usuario() {
  local u=$1 ruta=$2 url=$3 args=${4:-} dir nombre=${2##*/}
  if ((SIMULAR)); then echo "  [simular] como $u: $url $args"; return; fi
  # shellcheck disable=SC2016
  if como_usuario "$u" sh -c 'test -x "$HOME/$1"' _ "$ruta"; then
    ok "$nombre ya está instalado"; return
  fi
  dir=$(mktemp -d)
  chmod 755 "$dir"
  # Se descarga entero antes de ejecutarlo: un corte no deja medio script.
  # shellcheck disable=SC2086
  if descargar "$url" "$dir/instalador.sh" &&
    [[ $(head -c 2 "$dir/instalador.sh") == '#!' ]] && chmod 644 "$dir/instalador.sh" &&
    como_usuario "$u" timeout 900 bash "$dir/instalador.sh" $args &&
    como_usuario "$u" sh -c 'test -x "$HOME/$1"' _ "$ruta"; then
    ok "$nombre instalado para $u"
  else
    aviso "No se pudo instalar $nombre; repite el script más tarde"
  fi
  rm -rf "$dir"
}

paso_cli_ia() {
  titulo "Claude Code, Antigravity y Codex"
  local u entrada
  u=$(usuario_real)
  if [[ -z $u ]]; then
    aviso "No sé para qué usuario instalarlas; ejecuta el script con sudo desde tu usuario"; return
  fi
  if ((!SIMULAR)) && ! como_usuario "$u" bash -c "$PATH_BASHRC"; then
    aviso "No se pudo ajustar el PATH de $u"
  fi
  for entrada in "${CLI_IA[@]}"; do
    instalar_para_usuario "$u" ".local/bin/${entrada%%|*}" "${entrada#*|}"
  done
}

# ------------------------------------------------ lenguajes de desarrollo

# PHP y PostgreSQL desde Debian; Go, Node y Composer desde sus fuentes
# oficiales, con su firma o suma SHA-256; Rust (rustup) y uv para el usuario.
PKG_PHP=(php-cli php-mbstring php-xml php-curl php-zip php-intl php-pgsql
  php-sqlite3 php-bcmath php-gd unzip)
GO_DIR=/usr/local/go
NODE_CLAVE=/usr/share/keyrings/nodesource.asc
NODE_LISTA=/etc/apt/sources.list.d/nodesource.sources
COMPOSER=/usr/local/bin/composer
COMPOSER_URL=https://getcomposer.org/download/latest-stable/composer.phar
# ruta en $HOME|instalador oficial|argumentos
# npm instala los paquetes globales (-g) en ~/.local, sin sudo y sin tocar
# los archivos del paquete nodejs. ~/.local/bin ya está en el PATH.
# shellcheck disable=SC2016
NPM_PREFIJO='[ "$(npm config get prefix)" = "$HOME/.local" ] || npm config set prefix "$HOME/.local"'
# pnpm con su binario nativo (su script de instalación solo lo enlaza) y sus
# comandos globales (pnpm add -g) también en ~/.local/bin.
# shellcheck disable=SC2016
PNPM_INSTALAR='command -v pnpm >/dev/null || npm install -g pnpm --allow-scripts=pnpm || exit 1
[ "$(pnpm config get global-bin-dir)" = "$HOME/.local/bin" ] || pnpm config set global-bin-dir "$HOME/.local/bin"'

DEV_USUARIO=(
  ".cargo/bin/cargo|https://sh.rustup.rs|-y --no-modify-path --profile minimal --component clippy,rustfmt"
  ".local/bin/uv|https://astral.sh/uv/install.sh|"
)
# shellcheck disable=SC2016
DEV_BASHRC='grep -qsE "(LPI|envy16-debian): Go y Rust" "$HOME/.bashrc" ||
  printf "\n%s\n%s\n" "# LPI: Go y Rust" "export PATH=\"\$PATH:/usr/local/go/bin:\$HOME/go/bin:\$HOME/.cargo/bin\"" >>"$HOME/.bashrc"'

descargar() { # url destino
  curl -fsSL --proto '=https' --proto-redir '=https' --retry 3 -o "$2" "$1"
}

paso_php_postgresql() {
  titulo "PHP $(LC_ALL=C apt-cache policy php-cli | awk -F'[:+]' '/Candidate/{print $3; exit}') y PostgreSQL (Debian)"
  # Sin recomendados: PostgreSQL arrastraría sysstat, un recolector de
  # estadísticas que no hace falta.
  apt_instalar --no-install-recommends "${PKG_PHP[@]}" postgresql
  # Versiones anteriores del script lo instalaban así; se quita solo si entró
  # como recomendado (si se instaló a mano, apt lo marca como manual).
  if dpkg-query -W -f='${Status}' sysstat 2>/dev/null | grep -q 'ok installed' &&
    apt-mark showauto sysstat 2>/dev/null | grep -qx sysstat; then
    purgar sysstat
    ok "sysstat eliminado (lo había traído PostgreSQL como recomendado)"
  fi
  ejecutar systemctl enable --now postgresql
  # Debian ya escucha solo en localhost; el rol permite usar psql sin clave.
  local u=$1
  [[ -n $u ]] || return 0
  if ((SIMULAR)); then echo "  [simular] crear el rol y la base de datos $u en PostgreSQL"; return; fi
  if [[ $(runuser -u postgres -- psql -tAc "SELECT 1 FROM pg_roles WHERE rolname='$u'") == 1 ]]; then
    ok "PostgreSQL: el rol $u ya existe"
  else
    runuser -u postgres -- createuser --superuser "$u" &&
      runuser -u postgres -- createdb --owner="$u" "$u" &&
      ok "PostgreSQL: rol y base de datos $u (psql sin contraseña)" ||
      aviso "No se pudo crear el rol $u en PostgreSQL"
  fi
}

paso_go() {
  titulo "Go (oficial)"
  local version dir suma
  if ! version=$(curl -fsSL --retry 3 'https://go.dev/VERSION?m=text' | head -1) || [[ $version != go* ]]; then
    aviso "No se pudo consultar la versión de Go; repite el script más tarde"; return
  fi
  if [[ $(head -1 "$GO_DIR/VERSION" 2>/dev/null) == "$version" ]]; then ok "$version ya está instalado"; return; fi
  if ((SIMULAR)); then echo "  [simular] instalar $version en $GO_DIR"; return; fi
  dir=$(mktemp -d)
  if descargar "https://dl.google.com/go/$version.linux-amd64.tar.gz" "$dir/go.tgz" &&
    suma=$(curl -fsSL --retry 3 "https://dl.google.com/go/$version.linux-amd64.tar.gz.sha256") &&
    echo "$suma  $dir/go.tgz" | sha256sum -c --quiet; then
    rm -rf "$GO_DIR"
    tar -C "${GO_DIR%/*}" -xzf "$dir/go.tgz"
    ok "$version instalado en $GO_DIR"
  else
    aviso "No se pudo descargar o verificar Go; repite el script más tarde"
  fi
  rm -rf "$dir"
}

paso_node() {
  titulo "Node.js LTS (NodeSource)"
  local mayor
  # Primera versión LTS de la lista oficial (columna 10: nombre de la LTS)
  mayor=$(curl -fsSL --retry 3 https://nodejs.org/dist/index.tab |
    awk -F'\t' 'NR > 1 && $10 != "-" {sub(/^v/, "", $1); split($1, a, "."); print a[1]; exit}') || true
  if [[ ! $mayor =~ ^[0-9]+$ ]]; then aviso "No se pudo consultar la versión LTS de Node; repite el script más tarde"; return; fi
  if ((SIMULAR)); then echo "  [simular] repositorio node_$mayor.x de NodeSource e instalar nodejs"; return; fi
  if ! descargar https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key "$NODE_CLAVE.nuevo" ||
    ! grep -q 'BEGIN PGP PUBLIC KEY' "$NODE_CLAVE.nuevo"; then
    rm -f "$NODE_CLAVE.nuevo"
    aviso "No se pudo descargar la clave de NodeSource; repite el script más tarde"; return
  fi
  install -m 644 "$NODE_CLAVE.nuevo" "$NODE_CLAVE"
  rm -f "$NODE_CLAVE.nuevo"
  printf 'Types: deb\nURIs: https://deb.nodesource.com/node_%s.x\nSuites: nodistro\nComponents: main\nSigned-By: %s\n' \
    "$mayor" "$NODE_CLAVE" >"$NODE_LISTA"
  chmod 644 "$NODE_LISTA"
  if apt-get update && apt_instalar nodejs; then
    ok "Node.js $(node --version 2>/dev/null) y npm $(npm --version 2>/dev/null)"
  else
    aviso "No se pudo instalar Node.js desde NodeSource; repite el script más tarde"
  fi
}

paso_composer() {
  titulo "Composer (oficial)"
  local dir suma
  if ((SIMULAR)); then echo "  [simular] descargar y verificar $COMPOSER_URL en $COMPOSER"; return; fi
  dir=$(mktemp -d)
  if descargar "$COMPOSER_URL" "$dir/composer.phar" &&
    suma=$(curl -fsSL --retry 3 "$COMPOSER_URL.sha256") &&
    echo "${suma%% *}  $dir/composer.phar" | sha256sum -c --quiet; then
    if [[ -e $COMPOSER ]] && cmp -s "$dir/composer.phar" "$COMPOSER"; then
      ok "Composer ya está en la última versión"
    else
      install -m 755 "$dir/composer.phar" "$COMPOSER"
      ok "Composer $(COMPOSER_ALLOW_SUPERUSER=1 php "$COMPOSER" --version 2>/dev/null | awk '{print $3}') en $COMPOSER"
    fi
  else
    aviso "No se pudo descargar o verificar Composer; repite el script más tarde"
  fi
  rm -rf "$dir"
}

paso_dev() {
  local u entrada resto
  u=$(usuario_real)
  paso_php_postgresql "$u"
  paso_go
  paso_node
  paso_composer
  titulo "Rust (rustup) y uv"
  if [[ -z $u ]]; then
    aviso "No sé para qué usuario instalarlos; ejecuta el script con sudo desde tu usuario"; return
  fi
  if ((!SIMULAR)) && ! como_usuario "$u" bash -c "$PATH_BASHRC"$'\n'"$DEV_BASHRC"; then
    aviso "No se pudo ajustar el PATH de $u"
  fi
  for entrada in "${DEV_USUARIO[@]}"; do
    resto=${entrada#*|}
    instalar_para_usuario "$u" "${entrada%%|*}" "${resto%%|*}" "${resto#*|}"
  done
  if command -v npm >/dev/null; then
    if ((SIMULAR)); then echo "  [simular] npm config set prefix ~/.local (como $u)"
    elif como_usuario "$u" bash -c "$NPM_PREFIJO"; then ok "npm -g instala en ~/.local de $u, sin sudo"
    else aviso "No se pudo ajustar la carpeta de paquetes globales de npm"; fi
    if ((SIMULAR)); then echo "  [simular] npm install -g pnpm (como $u)"
    elif como_usuario "$u" bash -c "$PNPM_INSTALAR"; then
      ok "pnpm $(como_usuario "$u" pnpm --version 2>/dev/null) para $u"
    else aviso "No se pudo instalar pnpm; repite el script más tarde"; fi
  fi
}

# --------------------------------------------------------------------- WiFi

# Lee el valor de una opción dentro del bloque "iface $2 inet ..." de $1.
leer_opcion_iface() {
  IFACE=$2 OPCION=$3 awk '
    $1 ~ /^(iface|auto|mapping|rename|source|source-directory)$/ || $1 ~ /^allow-/ {
      dentro = ($1 == "iface" && $2 == ENVIRON["IFACE"] && $3 == "inet"); next }
    dentro && $1 == ENVIRON["OPCION"] {
      sub(/^[[:space:]]*[^[:space:]]+[[:space:]]+/, ""); sub(/[[:space:]]+$/, ""); print; exit }
  ' "$1"
}

# Escribe por la salida el archivo $1 sin nada relativo a la interfaz $2.
quitar_iface() {
  IFACE=$2 awk '
    $1 == "iface" { dentro = ($2 == ENVIRON["IFACE"]); if (dentro) next; print; next }
    $1 == "auto" || $1 ~ /^allow-/ {
      dentro = 0; linea = $1; n = 0; estaba = 0
      for (i = 2; i <= NF; i++) if ($i == ENVIRON["IFACE"]) estaba = 1; else { linea = linea " " $i; n++ }
      if (!estaba) print; else if (n) print linea
      next }
    $1 ~ /^(mapping|rename|source|source-directory)$/ { dentro = 0 }
    dentro && NF && $1 !~ /^#/ { next }
    { print }
  ' "$1"
}

# Perfil de NetworkManager. El SSID va como bytes para admitir cualquier
# carácter; en la clave se escapan la barra invertida y los espacios iniciales.
perfil_nm() { # interfaz ssid clave
  local iface=$1 ssid=$2 psk=$3 bytes inicio
  bytes=$(printf '%s' "$ssid" | od -An -v -tu1 | tr -s ' \n' ';' | sed 's/^;//; s/;*$/;/')
  psk=${psk//\\/\\\\}
  inicio=${psk%%[! ]*}
  psk="${inicio// /\\s}${psk#"$inicio"}"
  printf '[connection]\nid=wifi-%s\nuuid=%s\ntype=wifi\nautoconnect=true\n\n' \
    "$iface" "$(</proc/sys/kernel/random/uuid)"
  printf '[wifi]\nmode=infrastructure\nssid=%s\n\n' "$bytes"
  if [[ -n $psk ]]; then
    printf '[wifi-security]\nkey-mgmt=wpa-psk\npsk=%s\n\n' "$psk"
  fi
  printf '[ipv4]\nmethod=auto\n\n[ipv6]\nmethod=auto\n'
}

paso_wifi() {
  titulo "WiFi: del instalador a NetworkManager"
  if [[ ! -r $INTERFACES ]]; then
    ((SIMULAR)) && { aviso "Sin root no puedo leer $INTERFACES; se revisará al instalar"; return; }
    ok "No existe $INTERFACES; nada que migrar"; return
  fi
  local iface ssid psk nuevo perfil
  iface=$(awk '$1=="iface" && $2 ~ /^wl/ {print $2; exit}' "$INTERFACES")
  if [[ -z $iface ]]; then ok "NetworkManager ya gestiona el WiFi"; return; fi
  if ! grep -qE "^[[:space:]]*iface[[:space:]]+$iface[[:space:]]+inet[[:space:]]+dhcp" "$INTERFACES"; then
    aviso "$iface no usa DHCP; no la toco. Migra esa configuración a mano."; return
  fi
  ssid=$(leer_opcion_iface "$INTERFACES" "$iface" wpa-ssid)
  psk=$(leer_opcion_iface "$INTERFACES" "$iface" wpa-psk)
  [[ -n $ssid ]] || ssid=$(leer_opcion_iface "$INTERFACES" "$iface" wireless-essid)
  if [[ -z $ssid ]] || grep -qE '^[[:space:]]*wireless-key' "$INTERFACES"; then
    aviso "No reconozco la configuración de $iface; no la toco."; return
  fi
  if ((SIMULAR)); then
    echo "  [simular] mover la red de $iface a $DIR_NM"; return
  fi
  respaldar "$INTERFACES"
  perfil=$DIR_NM/wifi-$iface.nmconnection
  install -d -m 700 "$DIR_NM"
  (umask 077; perfil_nm "$iface" "$ssid" "$psk" >"$perfil")
  chmod 600 "$perfil"
  nuevo=$(mktemp)
  quitar_iface "$INTERFACES" "$iface" >"$nuevo"
  install -m 600 "$nuevo" "$INTERFACES"
  rm -f "$nuevo"
  # No se corta la conexión actual: el cambio se aplica al reiniciar.
  ok "$iface pasará a NetworkManager al reiniciar, con la misma red y clave"
}

# ---------------------------------------------------- servicios y seguridad

# Asteriscos al escribir la contraseña de sudo, como en Ubuntu y Fedora.
# Archivo propio en sudoers.d (no se toca /etc/sudoers); se valida con visudo
# antes de instalarlo, porque un error ahí dejaría sin sudo.
SUDO_PWFEEDBACK=/etc/sudoers.d/lpi-pwfeedback

# ------------------------------------------------- carpeta Developer

# ~/Developer junto a Descargas, Documentos..., con un icono de carpeta de
# desarrollo (un martillo) al estilo de Adwaita. GNOME guarda el icono de
# cada carpeta con gio, que necesita la sesión gráfica: lo aplica un ayudante
# al iniciar sesión, una sola vez por usuario (si borras la carpeta, no vuelve).
# Se asigna por ruta: Nautilus no muestra el icono si se asigna por nombre.
DEV_CARPETA=Developer
DEV_ICONO=/usr/share/icons/hicolor/scalable/places/folder-development.svg
DEV_AYUDANTE=/usr/local/libexec/lpi-carpeta-developer
DEV_AUTOARRANQUE=/etc/xdg/autostart/lpi-carpeta-developer.desktop
DEV_ICONO_SVG='<?xml version="1.0" encoding="UTF-8"?>
<svg height="128px" viewBox="0 0 128 128" width="128px" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
    <linearGradient id="a" gradientTransform="matrix(0.45451 0 0 0.455522 -1210.292114 616.172607)" gradientUnits="userSpaceOnUse" x1="2689.251953" x2="2918.069824" y1="-1106.802979" y2="-1106.802979">
        <stop offset="0" stop-color="#62a0ea"/>
        <stop offset="0.0576991" stop-color="#afd4ff"/>
        <stop offset="0.122204" stop-color="#62a0ea"/>
        <stop offset="0.873306" stop-color="#62a0ea"/>
        <stop offset="0.955997" stop-color="#c0d5ea"/>
        <stop offset="1" stop-color="#62a0ea"/>
    </linearGradient>
    <path d="m 21.976562 12 c -5.527343 0 -9.976562 4.460938 -9.976562 10 v 86.03125 c 0 5.542969 4.449219 10 9.976562 10 h 84.042969 c 5.53125 0 9.980469 -4.457031 9.980469 -10 v -72.085938 c 0 -6.628906 -5.359375 -12 -11.972656 -12 h -46.027344 c -2.453125 0 -4.695312 -1.386718 -5.796875 -3.582031 l -1.503906 -2.992187 c -1.65625 -3.292969 -5.019531 -5.371094 -8.699219 -5.371094 z m 0 0" fill="#438de6"/>
    <path d="m 65.976562 36 c -2.746093 0 -5.226562 1.101562 -7.027343 2.890625 c -2.273438 2.253906 -5.382813 5.109375 -8.632813 5.109375 h -28.339844 c -5.527343 0 -9.976562 4.460938 -9.976562 10 v 54.03125 c 0 5.542969 4.449219 10 9.976562 10 h 84.042969 c 5.53125 0 9.980469 -4.457031 9.980469 -10 v -62.03125 c 0 -5.539062 -4.449219 -10 -9.980469 -10 z m 0 0" fill="url(#a)"/>
    <path d="m 65.976562 32 c -2.746093 0 -5.226562 1.101562 -7.027343 2.890625 c -2.273438 2.253906 -5.382813 5.109375 -8.632813 5.109375 h -28.339844 c -5.527343 0 -9.976562 4.460938 -9.976562 10 v 55.976562 c 0 5.539063 4.449219 10 9.976562 10 h 84.042969 c 5.53125 0 9.980469 -4.460937 9.980469 -10 v -63.976562 c 0 -5.539062 -4.449219 -10 -9.980469 -10 z m 0 0" fill="#a4caee"/>
    <g fill="#438de6" transform="rotate(45 64 76)">
        <path d="m 52 59 h 20 c 2.2 0 4 1.8 4 4 v 3 c 0 2.2 -1.8 4 -4 4 h -20 l -4 -3 v -5 z"/>
        <rect x="61" y="69" width="6" height="25" rx="3"/>
    </g>
</svg>'
# shellcheck disable=SC2016
DEV_AYUDANTE_TEXTO='#!/bin/sh
# LPI: crea ~/Developer con su icono, una vez por usuario
marca="${XDG_STATE_HOME:-$HOME/.local/state}/lpi/carpeta-developer"
[ -e "$marca" ] && exit 0
mkdir -p "$HOME/Developer" &&
  gio set "$HOME/Developer" metadata::custom-icon "file://'"$DEV_ICONO"'" &&
  mkdir -p "${marca%/*}" && touch "$marca" || exit 1
# Nautilus guarda en memoria la información de las carpetas: si ya arrancó,
# se reinicia para que muestre el icono (recién iniciada la sesión, sin ventanas).
if pgrep -u "$(id -u)" -x nautilus >/dev/null; then nautilus -q; fi
'
DEV_AUTOARRANQUE_TEXTO="[Desktop Entry]
Type=Application
Name=LPI: carpeta Developer
Exec=$DEV_AYUDANTE
OnlyShowIn=GNOME;
NoDisplay=true
"

paso_carpeta_developer() {
  local u
  u=$(usuario_real)
  titulo "Carpeta ~/$DEV_CARPETA"
  if ((SIMULAR)); then
    echo "  [simular] crear ~/$DEV_CARPETA para ${u:-?}"
    [[ $ESCRITORIO == gnome ]] && echo "  [simular] icono en $DEV_ICONO, ayudante $DEV_AYUDANTE y $DEV_AUTOARRANQUE"
    return
  fi
  if [[ -n $u ]] && como_usuario "$u" mkdir -p "$(getent passwd "$u" | cut -d: -f6)/$DEV_CARPETA"; then
    ok "~/$DEV_CARPETA lista para $u"
  else
    aviso "No sé para qué usuario crear ~/$DEV_CARPETA; ejecuta el script con sudo desde tu usuario"
  fi
  [[ $ESCRITORIO == gnome ]] || return 0
  install -d -m 755 "${DEV_ICONO%/*}" "${DEV_AYUDANTE%/*}" "${DEV_AUTOARRANQUE%/*}"
  printf '%s\n' "$DEV_ICONO_SVG" >"$DEV_ICONO"
  printf '%s' "$DEV_AYUDANTE_TEXTO" >"$DEV_AYUDANTE"
  printf '%s' "$DEV_AUTOARRANQUE_TEXTO" >"$DEV_AUTOARRANQUE"
  chmod 644 "$DEV_ICONO" "$DEV_AUTOARRANQUE"
  chmod 755 "$DEV_AYUDANTE"
  gtk-update-icon-cache -q -t /usr/share/icons/hicolor 2>/dev/null || true
  ok "Icono de carpeta de desarrollo; se aplica al iniciar sesión"
}

paso_sudo_asteriscos() {
  titulo "Asteriscos en la contraseña de sudo"
  if ((SIMULAR)); then echo "  [simular] escribir y validar $SUDO_PWFEEDBACK"; return; fi
  local tmp
  tmp=$(mktemp)
  printf '# LPI: muestra asteriscos al escribir la contraseña de sudo\nDefaults pwfeedback\n' >"$tmp"
  if visudo -c -q -f "$tmp" >/dev/null 2>&1; then
    install -m 440 -o root -g root "$tmp" "$SUDO_PWFEEDBACK"
    ok "sudo muestra un asterisco por cada carácter de la contraseña"
  else
    aviso "visudo rechazó la configuración; no se toca sudo"
  fi
  rm -f "$tmp"
}

paso_servicios() {
  titulo "Energía, temperatura, SSH y firewall"
  ejecutar systemctl enable thermald power-profiles-daemon NetworkManager bluetooth fstrim.timer

  if ((!CON_SSH)) && en_sesion_ssh; then
    aviso "Estás conectado por SSH: lo conservo para no dejarte fuera"
    CON_SSH=1
  fi
  ejecutar ufw default deny incoming
  ejecutar ufw default allow outgoing
  if ((CON_SSH)); then
    apt_instalar openssh-server
    ejecutar ufw allow 22/tcp
  elif systemctl cat ssh.service >/dev/null 2>&1; then
    ejecutar systemctl disable --now ssh.service
    systemctl cat ssh.socket >/dev/null 2>&1 && ejecutar systemctl disable --now ssh.socket
    ok "SSH desactivado (usa --con-ssh si lo necesitas)"
  fi
  ejecutar ufw --force enable
}

# ------------------------------------------------------------- verificación

# ¿Todos los amplificadores Cirrus tienen su firmware DSP cargado? El kernel
# busca primero archivos más específicos que HP no publica ("failed to load
# ... (-2)") y luego carga el genérico: esos mensajes no son un fallo.
cirrus_firmware_cargado() {
  local c id n=0 malos=0
  for c in /proc/asound/card[0-9]*; do
    [[ -d $c ]] || continue
    while IFS= read -r id; do
      n=$((n + 1))
      amixer -c "${c##*card}" cget "$id" 2>/dev/null | grep -q ': values=on' || malos=1
    done < <(amixer -c "${c##*card}" controls 2>/dev/null | grep 'DSP1 Firmware Load' | cut -d, -f1)
  done
  ((n > 0 && malos == 0))
}

# udisks2 anterior a 2.12 toma el tamaño de un NVMe del campo TNVMCAP, que
# muchos SSD (este SK hynix incluido) dejan en 0: entonces GNOME muestra
# "Capacidad del disco: (null)" en Acerca de. Se corrigió en udisks2 2.12.0.
UDISKS_CORREGIDO=2.12.0

disco_sin_tamano() { # ¿algún disco interno que udisks2 ve con tamaño 0?
  local d
  for d in $(busctl --system --list tree org.freedesktop.UDisks2 2>/dev/null | grep '/drives/'); do
    [[ $(busctl --system get-property org.freedesktop.UDisks2 "$d" \
      org.freedesktop.UDisks2.Drive Removable Size 2>/dev/null | tr '\n' ' ') == "b false t 0 " ]] && return 0
  done
  return 1
}

# Primera versión de udisks2 con la corrección en los repositorios configurados,
# como "versión origen"; vacío si aún no hay ninguna.
udisks_corregido_disponible() {
  LC_ALL=C apt-cache madison udisks2 2>/dev/null | awk -F' [|] ' -v min="$UDISKS_CORREGIDO" '
    $3 ~ / Packages$/ {
      v = $2; gsub(/ /, "", v)
      if (system("dpkg --compare-versions " v " ge " min) == 0) {
        split($3, o, " "); sub(/\/.*/, "", o[2]); print v, o[2]; exit } }'
}

verificar() {
  local fallos=0 avisos=0 k mod sb="" d video=0 malos u casa
  mal()  { fallo "$*"; fallos=$((fallos + 1)); }
  ojo()  { aviso "$*"; avisos=$((avisos + 1)); }
  k=$(uname -r)

  titulo "Secure Boot y NVIDIA"
  sb=$(mokutil --sb-state 2>&1 || true)
  if [[ $sb == *enabled* ]]; then ok "Secure Boot activado"
  else ojo "Secure Boot desactivado: actívalo en la BIOS (F10) cuando la clave esté inscrita"; fi
  if [[ ! -r $MOK_CERT ]]; then mal "No existe $MOK_CERT"
  elif clave_inscrita "$MOK_CERT"; then ok "Clave de firma inscrita en la UEFI"
  elif clave_pendiente "$MOK_CERT"; then mal "Clave en cola: reinicia y elige Enroll MOK en la pantalla azul"
  else mal "Clave sin inscribir: sudo mokutil --import $MOK_CERT, y reinicia"; fi
  mod=$(modulo_nvidia "$k")
  if [[ -z $mod ]]; then mal "No hay módulo NVIDIA para el kernel $k"
  elif [[ -r $MOK_CERT ]] && modulo_firmado_con "$mod" "$MOK_CERT"; then ok "Módulo de $k firmado con esa clave"
  else mal "El módulo de $k está firmado con otra clave: sudo dkms install --force nvidia-current/VERSION -k $k"; fi
  if mod=$(nvidia-smi --query-gpu=name,driver_version --format=csv,noheader 2>&1); then ok "$mod"
  else mal "nvidia-smi no responde"; fi
  if [[ -d /sys/module/nouveau ]]; then mal "nouveau está cargado"; else ok "nouveau no está cargado"; fi
  if grep -qs 'Runtime D3 status: *Enabled' /proc/driver/nvidia/gpus/*/power; then
    ok "Ahorro de energía de NVIDIA (RTD3): se apaga cuando no se usa"
  else
    ojo "Ahorro de energía de NVIDIA (RTD3) inactivo: la GPU gasta batería aunque no se use"
  fi
  if grep -qs 'PreserveVideoMemoryAllocations: 1' /proc/driver/nvidia/params &&
    [[ ! -r /sys/module/nvidia_drm/parameters/modeset || $(</sys/module/nvidia_drm/parameters/modeset) == Y ]]; then
    ok "NVIDIA lista para Wayland (modeset y memoria de vídeo)"
  else
    mal "NVIDIA sin opciones para Wayland: falta $NVIDIA_OPCIONES o reiniciar"
  fi
  d=$(loginctl list-sessions --no-legend 2>/dev/null | awk '{print $1}' |
    while read -r ses; do loginctl show-session "$ses" -p Type --value; done | grep -E 'wayland|x11' | head -1 || true)
  case $d in
    wayland) ok "Sesión gráfica en Wayland (escala propia para cada pantalla)" ;;
    x11) ojo "Sesión gráfica en X11: una sola escala para todas las pantallas" ;;
  esac

  titulo "Hardware"
  if [[ -d /sys/module/i915 ]]; then ok "Intel Iris Xe (i915)"; else mal "i915 no está cargado"; fi
  if grep -q sof /proc/asound/cards 2>/dev/null; then ok "Audio Intel SOF"; else mal "No aparece la tarjeta de sonido Intel"; fi
  # Audio por el HDMI de la NVIDIA: solo hay si el monitor conectado tiene
  # altavoces (lo anuncia en su EDID y llega como ELD).
  if [[ -d /proc/asound/NVidia ]]; then
    d=$(grep -hs 'monitor_name' /proc/asound/NVidia/eld* | sed 's/monitor_name[[:space:]]*//' | grep . | paste -sd, || true)
    if [[ -n $d ]]; then ok "Audio HDMI por NVIDIA: $d"
    else aviso "Audio HDMI por NVIDIA disponible; ningún monitor con altavoces conectado a su HDMI"; fi
  fi
  if [[ ! -d /sys/module/snd_hda_scodec_cs35l41 ]]; then mal "Amplificadores Cirrus sin cargar"
  elif cirrus_firmware_cargado; then ok "Amplificadores Cirrus CS35L41 con su firmware (protección de altavoces)"
  else ojo "Amplificadores Cirrus sin firmware DSP: el sonido de los altavoces será bajo"; fi
  if [[ -d /sys/class/bluetooth/hci0 ]]; then ok "Bluetooth"; else ojo "Bluetooth no detectado"; fi
  for d in /dev/video*; do [[ -e $d ]] && video=1; done
  if ((video)); then ok "Cámara"; else ojo "Sin cámara: revisa su bloqueo físico"; fi

  titulo "Red y seguridad"
  if nmcli -t -f TYPE,STATE device 2>/dev/null | grep '^wifi:connected' >/dev/null; then ok "WiFi gestionado por NetworkManager"
  else ojo "WiFi sin conectar: usa nmtui o el menú del escritorio"; fi
  if getent hosts deb.debian.org >/dev/null; then ok "Internet"; else mal "Sin internet"; fi
  if systemctl is-active -q ssh.service || systemctl is-active -q ssh.socket; then ojo "SSH está activo"; else ok "SSH desactivado"; fi
  if ((EUID == 0)); then
    if ufw status 2>/dev/null | grep '^Status: active' >/dev/null; then ok "Firewall activo"; else mal "Firewall inactivo"; fi
  elif grep -qs '^ENABLED=yes' /etc/ufw/ufw.conf; then ok "Firewall habilitado (con sudo se comprueba del todo)"
  else mal "Firewall sin habilitar"; fi

  titulo "Sistema"
  malos=$(systemctl --failed --no-legend --plain | awk '{print $1}' | tr '\n' ' ')
  if [[ -z $malos ]]; then ok "Sin servicios fallidos"; else mal "Servicios fallidos: $malos"; fi
  if [[ -z $(dpkg --audit 2>&1) ]]; then ok "Sin paquetes rotos"; else mal "Hay paquetes a medias: sudo dpkg --configure -a"; fi
  if command -v fwupdmgr >/dev/null; then
    d=0
    timeout 90 fwupdmgr get-updates --no-unreported-check --no-metadata-check >/dev/null 2>&1 || d=$?
    case $d in
      0) ojo "Hay actualizaciones de firmware. Para verlas: fwupdmgr get-updates; para instalarlas: sudo fwupdmgr update" ;;
      2) ok "Firmware sin actualizaciones pendientes en LVFS" ;;
      *) aviso "No se pudo consultar LVFS (sin red o sin catálogo todavía)" ;;
    esac
  else
    ojo "fwupd no está instalado"
  fi
  if disco_sin_tamano; then
    d=$(udisks_corregido_disponible)
    if dpkg --compare-versions "$(dpkg-query -W -f='${Version}' udisks2 2>/dev/null)" ge "$UDISKS_CORREGIDO"; then
      ojo "udisks2 ya tiene la corrección, pero sigue sin ver el tamaño del disco: reinicia"
    elif [[ -n $d ]]; then
      ojo "Ya hay udisks2 ${d% *} (${d#* }) con la corrección de la capacidad del disco: sudo apt install -t ${d#* } udisks2"
    else
      # Informativo: no cuenta como aviso hasta que haya solución instalable.
      aviso "Acerca de no muestra la capacidad del disco: falla de udisks2 $(dpkg-query -W -f='${Version}' udisks2 2>/dev/null) con este SSD."
      echo "         Se corrige con udisks2 $UDISKS_CORREGIDO, que llegará con Debian 14; este aviso lo dirá."
    fi
  fi
  if ((EUID == 0)); then
    malos=$(journalctl -k -b --no-pager 2>/dev/null |
      grep -iE 'cs35l41.*(fail|error)|module verification failed|Loading of .*module.* is rejected|failed to load firmware' || true)
    if cirrus_firmware_cargado; then
      malos=$(grep -vE 'cs35l41.*firmware: failed to load cirrus/.*\(-2\)' <<<"$malos" || true)
    fi
    malos=$(head -5 <<<"$malos")
    if [[ -z $malos ]]; then ok "Sin errores de firmware ni de firma en el kernel"
    else ojo "Mensajes del kernel por revisar:"; printf '%s\n' "$malos"; fi
    for d in "$DIR_RESPALDO" "$DIR_RESPALDO_ANTIGUO"; do
      if compgen -G "$d/interfaces.*" >/dev/null; then
        ojo "Queda una copia con la clave del WiFi. Si todo va bien: sudo rm $d/interfaces.*"
      fi
    done
  else
    aviso "Ejecútalo con sudo para revisar también el firewall y el kernel"
  fi

  if [[ $(systemctl get-default) == graphical.target ]]; then
    if command -v google-chrome-stable >/dev/null; then ok "Google Chrome"; else ojo "Google Chrome no está instalado"; fi
    if instalado firefox-esr && command -v google-chrome-stable >/dev/null; then
      ojo "Firefox sigue instalado; al repetir el script se quita y Chrome queda como único navegador"
    fi
  fi

  u=$(usuario_real)
  casa=$(getent passwd "${u:-root}" | cut -d: -f6)
  for d in "${CLI_IA[@]}"; do
    d=${d%%|*}
    if [[ -x $casa/.local/bin/$d ]]; then ok "$d"; else ojo "$d no está instalado para ${u:-root}"; fi
  done

  titulo "Desarrollo"
  for d in "$GO_DIR/bin/go" /usr/bin/php "$COMPOSER" /usr/bin/node /usr/bin/npm /usr/bin/psql; do
    if [[ -x $d ]]; then ok "${d##*/}"; else ojo "${d##*/} no está instalado"; fi
  done
  for d in "${DEV_USUARIO[@]}" .local/bin/pnpm; do
    d=${d%%|*}
    if [[ -x $casa/$d ]]; then ok "${d##*/} (${u:-root})"; else ojo "${d##*/} no está instalado para ${u:-root}"; fi
  done
  if systemctl is-active -q postgresql; then
    if ss -Hltn 'sport = :5432' 2>/dev/null | awk '{print $4}' | grep -qvE '^(127\.0\.0\.1|\[::1\]):5432$'; then
      mal "PostgreSQL escucha fuera de localhost"
    else
      ok "PostgreSQL activo, solo en localhost"
    fi
  else
    ojo "PostgreSQL no está activo: sudo systemctl start postgresql"
  fi

  titulo "Resultado: $fallos fallos, $avisos avisos"
  ((fallos == 0))
}

# ----------------------------------------------------------------- principal

comprobaciones() {
  titulo "Comprobaciones previas"
  local id="" version="" producto=""
  # shellcheck disable=SC1091
  id=$(. /etc/os-release && echo "$ID"); version=$(. /etc/os-release && echo "${VERSION_ID:-}")
  [[ $id == debian && $version == 13 ]] || morir "Este script es para Debian 13; aquí hay '$id $version'"
  [[ $(dpkg --print-architecture) == amd64 ]] || morir "Se necesita amd64"
  [[ -d /sys/firmware/efi ]] || morir "El sistema no arrancó en modo UEFI"
  producto=$(cat /sys/class/dmi/id/product_name 2>/dev/null || true)
  if [[ $producto != *ENVY* ]] || ! hay_nvidia; then
    ((FORZAR)) || morir "Equipo '$producto' no previsto. Usa --forzar si estás seguro."
    aviso "Equipo '$producto' no previsto; sigo por --forzar"
  else
    ok "$producto con NVIDIA"
  fi
  getent hosts deb.debian.org >/dev/null ||
    morir "Sin internet. Conecta el teléfono por USB con anclaje de red y repite."
  ok "Internet"
}

main() {
  while (($#)); do
    case $1 in
      --gnome) ESCRITORIO=gnome ;;
      --kde) ESCRITORIO=kde ;;
      --xfce) ESCRITORIO=xfce ;;
      --cinnamon) ESCRITORIO=cinnamon ;;
      --sin-escritorio) ESCRITORIO=no ;;
      --con-ssh) CON_SSH=1 ;;
      --extras) EXTRAS=1 ;;
      --fondo) FONDO=1 ;;
      --simular) SIMULAR=1 ;;
      --forzar) FORZAR=1 ;;
      --verificar) MODO=verificar ;;
      --ayuda | -h | --help) ayuda; exit 0 ;;
      *) morir "Opción desconocida: $1 (usa --ayuda)" ;;
    esac
    shift
  done

  if [[ $MODO == verificar ]]; then verificar; exit; fi

  if ((!SIMULAR)); then
    ((EUID == 0)) || morir "Ejecútalo con sudo, o como root tras 'su -'"
    exec > >(tee -a "$REGISTRO") 2>&1
    trap 'fallo "Se detuvo en la línea $LINENO: $BASH_COMMAND. Registro: $REGISTRO"' ERR
  fi
  MOK_PENDIENTE=0

  comprobaciones
  elegir_escritorio  # se pregunta al principio; luego todo es desatendido
  paso_repositorios
  titulo "Paquetes base, firmware, audio y energía"
  apt_instalar "${PKG_BASE[@]}"
  if ((EXTRAS)); then apt_instalar "${PKG_EXTRAS[@]}"; fi
  paso_firmware
  paso_nvidia
  paso_escritorio
  paso_ajustes_gnome
  paso_fondo
  paso_fuentes
  paso_chrome
  paso_cli_ia
  paso_dev
  paso_carpeta_developer
  paso_servicios
  paso_sudo_asteriscos
  paso_arranque
  paso_mok
  paso_wifi          # al final, para no arriesgar la red durante la descarga

  titulo "Listo. Ahora:"
  echo "  1. Reinicia:  sudo reboot"
  if ((MOK_PENDIENTE)); then
    echo "  2. Pantalla azul: Enroll MOK > Continue > Yes > contraseña temporal > Reboot"
    echo "     (si se pasa sin elegir nada, repite este script y vuelve a reiniciar)"
  else
    echo "  2. No habrá pantalla azul: la clave ya está inscrita"
  fi
  echo "  3. Si Secure Boot está apagado, actívalo en la BIOS (F10)"
  echo "  4. Comprueba: sudo bash $(basename "${BASH_SOURCE[0]}") --verificar"
  echo "  5. Inicia sesión en cada herramienta: gh auth login, claude, agy, codex"
  echo "     Para usarlas antes de reiniciar:  source ~/.bashrc"
  echo "  6. Lenguajes listos: go, cargo/rustc, php, composer, uv, node/npm/pnpm y psql"
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then main "$@"; fi
