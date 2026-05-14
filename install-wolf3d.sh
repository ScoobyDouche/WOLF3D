#!/usr/bin/env bash
# ============================================================================
# Wolfenstein 3D (id Software, 1992) — shareware DOS version
# Automated installer for Linux Mint / Ubuntu / Debian, x86_64
#
# Reads directly from the mounted CD. Runs DEICE via DOSBox to decompress
# the game data, copies the result into a permanent install directory, writes
# a DOSBox config, launcher, and menu entry, then launches.
#
# Usage:
#   ./install-wolf3d.sh             # auto-detect mounted disc
#   ./install-wolf3d.sh -y          # auto-detect, no prompts
#   ./install-wolf3d.sh -s /media/USER/WOLF3D   # explicit disc path
# ============================================================================

set -euo pipefail

# ----- config ---------------------------------------------------------------
INSTALL_DIR="${WOLF3D_DIR:-$HOME/.local/share/wolf3d}"
CONF_FILE="$INSTALL_DIR/dosbox.conf"
LAUNCHER="$HOME/.local/bin/wolf3d"
DESKTOP_FILE="$HOME/.local/share/applications/wolf3d.desktop"

SRC=""
ASSUME_YES=0

while getopts ":ys:h" opt; do
  case "$opt" in
    y) ASSUME_YES=1 ;;
    s) SRC="$OPTARG" ;;
    h) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "Unknown option. Try -h." >&2; exit 2 ;;
  esac
done

# ----- helpers --------------------------------------------------------------
msg()  { printf '\033[1;36m[*]\033[0m %s\n' "$*"; }
ok()   { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[X]\033[0m %s\n' "$*" >&2; exit 1; }

confirm() {
  (( ASSUME_YES )) && return 0
  local ans
  read -rp "$1 [y/N] " ans
  [[ "$ans" =~ ^[Yy]$ ]]
}

find_ci_path() {
  local base="$1" rel="$2"
  local current="$base"
  local seg hit
  local -a segments
  IFS='/' read -ra segments <<<"$rel"
  for seg in "${segments[@]}"; do
    [[ -z "$seg" ]] && continue
    hit="$(find "$current" -maxdepth 1 -mindepth 1 -iname "$seg" -print -quit 2>/dev/null)"
    [[ -n "$hit" ]] || return 1
    current="$hit"
  done
  printf '%s\n' "$current"
}

is_wolf3d_disc() {
  local d="$1"
  [[ -d "$d" ]] || return 1
  find_ci_path "$d" "wolf3d.exe" >/dev/null 2>&1 && return 0
  find "$d" -maxdepth 2 -iname 'wolf3d.exe' -print -quit 2>/dev/null | grep -q . && return 0
  return 1
}

find_disc_root() {
  local d="$1"
  local p
  p="$(find_ci_path "$d" "wolf3d.exe" 2>/dev/null)" && { dirname "$p"; return; }
  p="$(find "$d" -maxdepth 2 -iname 'wolf3d.exe' -print -quit 2>/dev/null)"
  [[ -n "$p" ]] && { dirname "$p"; return; }
  return 1
}

# ----- 1. locate the disc --------------------------------------------------
if [[ -z "$SRC" ]]; then
  msg "Looking for a mounted Wolfenstein 3D disc..."
  for base in "/media/$USER" "/run/media/$USER" /media /mnt; do
    [[ -d "$base" ]] || continue
    while IFS= read -r -d '' d; do
      if is_wolf3d_disc "$d"; then
        SRC="$d"
        break 2
      fi
    done < <(find "$base" -mindepth 1 -maxdepth 2 -type d -print0 2>/dev/null)
  done
  [[ -n "$SRC" ]] || die "Couldn't auto-find the disc. Pass it explicitly:
  $0 -y -s /media/$USER/WOLF3D"
fi

is_wolf3d_disc "$SRC" || die "Doesn't look like a Wolfenstein 3D disc: $SRC
(expected wolf3d.exe somewhere within two levels of the root)"

ok "Disc found: $SRC"
DISC_ROOT="$(find_disc_root "$SRC")"
ok "Game root on disc: $DISC_ROOT"

# ----- 2. install host packages --------------------------------------------
need=()
command -v dosbox >/dev/null 2>&1 || need+=(dosbox)

if (( ${#need[@]} )); then
  msg "Need to install: ${need[*]}"
  if confirm "Run sudo apt to install these now?"; then
    sudo apt-get update
    sudo apt-get install -y "${need[@]}"
  else
    die "Cannot continue without required packages."
  fi
fi
ok "Host packages ready."

# ----- 3. prepare install directory ----------------------------------------
if [[ -d "$INSTALL_DIR" ]]; then
  warn "Existing install found at $INSTALL_DIR"
  if confirm "Wipe it and start fresh?"; then
    rm -rf "$INSTALL_DIR"
  else
    die "Aborted by user."
  fi
fi

msg "Creating install directory at $INSTALL_DIR"
mkdir -p "$INSTALL_DIR"

# ----- 4. copy disc files ---------------------------------------------------
msg "Copying files from disc..."
cp -r "$DISC_ROOT"/. "$INSTALL_DIR"/
chmod -R u+rwX "$INSTALL_DIR"
ok "Files copied."

# ----- 5. write DOSBox config ----------------------------------------------
msg "Writing DOSBox config"
cat > "$CONF_FILE" <<EOF
[sdl]
fullscreen=false
fulldouble=false
fullresolution=original
windowresolution=original
output=surface
autolock=true
sensitivity=100
waitonerror=true
priority=higher,normal
mapperfile=mapper-wolf3d.map
usescancodes=true

[dosbox]
machine=svga_s3
captures=capture
memsize=16

[render]
frameskip=0
aspect=true
scaler=normal2x

[cpu]
core=auto
cputype=auto
# Wolfenstein 3D runs well around 7000 cycles on original hardware.
# Raise this if it feels sluggish on your system.
cycles=7000
cycleup=500
cycledown=500

[mixer]
nosound=false
rate=22050
blocksize=2048
prebuffer=20

[midi]
mpu401=intelligent
mididevice=default
midiconfig=

[sblaster]
sbtype=sb16
sbbase=220
irq=7
dma=1
hdma=5
sbmixer=true
oplmode=auto
oplemu=default
oplrate=22050

[gus]
gus=false

[speaker]
pcspeaker=true
pcrate=22050
tandy=off
disney=false

[joystick]
joysticktype=none

[serial]
serial1=dummy

[dos]
xms=true
ems=true
umb=true

[autoexec]
mount c "$INSTALL_DIR"
c:
wolf3d.exe
exit
EOF
ok "DOSBox config written."

# ----- 7. launcher + desktop entry -----------------------------------------
mkdir -p "$(dirname "$LAUNCHER")" "$(dirname "$DESKTOP_FILE")"

cat > "$LAUNCHER" <<EOF
#!/usr/bin/env bash
# Auto-generated launcher for Wolfenstein 3D (DOS shareware)
exec dosbox -conf "$CONF_FILE" -noconsole "\$@"
EOF
chmod +x "$LAUNCHER"

cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Type=Application
Name=Wolfenstein 3D
Comment=id Software (1992) — DOS shareware via DOSBox
Exec=$LAUNCHER
Categories=Game;
Terminal=false
EOF

update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true

ok "Launcher script:  $LAUNCHER"
ok "Menu entry:       $DESKTOP_FILE"

case ":$PATH:" in
  *":$HOME/.local/bin:"*) : ;;
  *) warn "$HOME/.local/bin is not on your PATH — add it to ~/.bashrc to launch by name." ;;
esac

# ----- 8. launch -----------------------------------------------------------
echo
ok "Install complete. The disc is no longer needed."
msg "Launching Wolfenstein 3D..."
echo
exec "$LAUNCHER"
