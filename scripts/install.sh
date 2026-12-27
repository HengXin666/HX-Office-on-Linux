#!/bin/bash
# Install the ms-office launcher, menu entries, icons, shadow helper and registry tweaks into a TuxOffice prefix
# usage: scripts/install.sh [--dry-run] | --restore <backup dir>
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
conf=${MS_OFFICE_CONF:-${XDG_CONFIG_HOME:-$HOME/.config}/ms-office/env}
# shellcheck source=/dev/null
[ -f "$conf" ] && . "$conf"
TUXOFFICE_HOME=${TUXOFFICE_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/tuxoffice}
prefix=${MS_OFFICE_PREFIX:-$TUXOFFICE_HOME/prefixes/office}
runner=${TUXOFFICE_SYSTEM_RUNNER:-/usr/lib/tuxoffice/runner}
[ -x "$runner/bin/wine" ] || runner=$TUXOFFICE_HOME/runners/$(ls "$TUXOFFICE_HOME/runners" 2>/dev/null | head -1)
tux=${MS_OFFICE_TUXOFFICE:-$(command -v tuxoffice || echo /usr/bin/tuxoffice)}
bin_dir=${MS_OFFICE_BIN_DIR:-$HOME/.local/bin}
data=${XDG_DATA_HOME:-$HOME/.local/share}
state=${XDG_STATE_HOME:-$HOME/.local/state}/ms-office
office=$prefix/drive_c/Program\ Files/Microsoft\ Office/root/Office16
dry=0

wine() { WINEPREFIX=$prefix WINEDEBUG=-all "$runner/bin/wine" "$@"; }
run() { if [ $dry = 1 ]; then echo "would: $*"; else "$@"; fi; }
die() { echo "install.sh: $*" >&2; exit 1; }

office_running() { pgrep -u "$(id -u)" -f 'Office16\\(WINWORD|EXCEL|POWERPNT|OUTLOOK)\.EXE' >/dev/null; }

restore() {
  local b=$1
  [ -d "$b" ] || die "no backup at $b"
  office_running && die "close Word, Excel and PowerPoint first"
  for f in "$b"/files/*; do
    case $(basename "$f") in
      ms-office) cp -p "$f" "$bin_dir/ms-office" ;;
      *.desktop) cp -p "$f" "$data/applications/" ;;
    esac
  done
  wine reg delete 'HKCU\Software\Microsoft\Office\16.0\Common\Logging' /f >/dev/null 2>&1 || true
  wine reg delete 'HKCU\Software\Microsoft\Office\16.0\Common\Graphics' /f >/dev/null 2>&1 || true
  for r in "$b"/reg/*.reg; do [ -s "$r" ] && wine regedit /S "$r"; done
  rm -f "$prefix/drive_c/ms-office/office-noshadow.exe"
  WINEPREFIX=$prefix "$runner/bin/wineserver" -w
  echo "restored from $b"
}

case ${1:-} in
  --restore) restore "${2:?backup dir}"; exit 0 ;;
  --dry-run) dry=1 ;;
  "") ;;
  *) die "usage: install.sh [--dry-run] | --restore <backup dir>" ;;
esac

[ -x "$runner/bin/wine" ] || die "no TuxOffice runner at $runner (set TUXOFFICE_SYSTEM_RUNNER in $conf)"
[ -f "$office/WINWORD.EXE" ] || die "no Office in $prefix (set MS_OFFICE_PREFIX in $conf)"
[ -x "$tux" ] || die "no tuxoffice at $tux (set MS_OFFICE_TUXOFFICE in $conf)"
office_running && die "close Word, Excel and PowerPoint first"

backup=$state/backup-$(date +%Y%m%d-%H%M%S)
run mkdir -p "$backup/files" "$backup/reg"
for f in "$bin_dir/ms-office" "$data"/applications/ms-office-*.desktop; do
  [ -f "$f" ] && run cp -p "$f" "$backup/files/"
done
for k in 'HKEY_CURRENT_USER\Software\Microsoft\Office\16.0\Common\Logging' \
         'HKEY_CURRENT_USER\Software\Microsoft\Office\16.0\Common\Graphics' \
         'HKEY_CURRENT_USER\Control Panel\Desktop'; do
  n=$(echo "$k" | tr -c 'A-Za-z0-9\n' _)
  run wine regedit /E "$backup/reg/$n.reg" "$k" || true
done

run install -Dm755 "$here/bin/ms-office" "$bin_dir/ms-office"
for d in "$here"/applications/*.desktop.in; do
  out=$data/applications/$(basename "${d%.in}")
  if [ $dry = 1 ]; then echo "would: write $out"; else
    mkdir -p "$data/applications"; sed "s#@BIN@#$bin_dir/ms-office#g" "$d" >"$out"; fi
done
icons=$data/icons/hicolor/256x256/apps
for pair in word:WINWORD excel:EXCEL powerpoint:POWERPNT; do
  id=${pair%%:*} exe=${pair#*:}
  [ -s "$icons/ms-office-$id.png" ] && continue
  run mkdir -p "$icons"
  run python3 -I "$(dirname "$(readlink -f "$tux")")/lib/peicon.py" "$office/$exe.EXE" "$icons/ms-office-$id.png" || echo "no icon for $id"
done
run install -Dm644 "$here/helper/office-noshadow.exe" "$prefix/drive_c/ms-office/office-noshadow.exe"
run wine regedit /S "$here/reg/office-tweaks.reg"
run env WINEPREFIX="$prefix" "$runner/bin/wineserver" -w
command -v update-desktop-database >/dev/null && run update-desktop-database -q "$data/applications" || true
command -v kbuildsycoca6 >/dev/null && run kbuildsycoca6 --noincremental >/dev/null 2>&1 || true
echo "installed; undo with: $0 --restore $backup"
