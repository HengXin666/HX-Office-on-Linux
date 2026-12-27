#!/bin/bash
# Private headless KWin with Xwayland and a copy of the prefix, for testing Office without touching the live desktop
# usage: test-display.sh copy | start | run <command...> | shot <file.png> | stop | clean
set -eu
T=${MS_OFFICE_TEST_DIR:-$HOME/.cache/ms-office-test}
conf=${MS_OFFICE_CONF:-${XDG_CONFIG_HOME:-$HOME/.config}/ms-office/env}
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
mkdir -p "$T/run" "$T/cfg"

live_prefix() {
  # shellcheck source=/dev/null
  [ -f "$conf" ] && . "$conf"
  echo "${MS_OFFICE_PREFIX:-${TUXOFFICE_HOME:-$HOME/.local/share/tuxoffice}/prefixes/office}"
}

case ${1:-} in
copy)
  # A copy has its own wineserver, so tests never share state with the live Office
  [ -d "$T/prefix" ] || cp -a "$(live_prefix)" "$T/prefix"
  grep -v '^MS_OFFICE_PREFIX=' "$conf" 2>/dev/null >"$T/env" || true
  { echo "MS_OFFICE_PREFIX=$T/prefix"; echo "XDG_STATE_HOME=$T/state"; } >>"$T/env"
  printf '[Xwayland]\nXwaylandEisNoPrompt=true\n' >"$T/cfg/kwinrc"
  printf '[Daemon]\nAutolock=false\nLockOnResume=false\n' >"$T/cfg/kscreenlockerrc"
  echo "copied to $T/prefix; launcher settings for it: MS_OFFICE_CONF=$T/env" ;;
start)
  [ -f "$T/run/env" ] && { echo "already running"; exit 0; }
  cat >"$T/run/child.sh" <<C
#!/bin/bash
printf 'DISPLAY=%s\nWAYLAND_DISPLAY=%s\nDBUS_SESSION_BUS_ADDRESS=%s\n' "\$DISPLAY" "\$WAYLAND_DISPLAY" "\$DBUS_SESSION_BUS_ADDRESS" >"$T/run/env.tmp"
mv "$T/run/env.tmp" "$T/run/env"
exec sleep infinity
C
  chmod +x "$T/run/child.sh"
  setsid env -u DISPLAY -u WAYLAND_DISPLAY -u DBUS_SESSION_BUS_ADDRESS -u XAUTHORITY \
    XDG_CONFIG_HOME="$T/cfg" XDG_CACHE_HOME="$T/cache" XDG_DATA_HOME="$T/data" KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 \
    dbus-run-session -- kwin_wayland --virtual --xwayland --socket ms-office-test \
    --width "${W:-2259}" --height "${H:-1271}" --scale "${S:-1.7}" \
    --exit-with-session "$T/run/child.sh" >"$T/run/kwin.log" 2>&1 </dev/null &
  echo $! >"$T/run/session.pid"
  for _ in $(seq 1 30); do [ -f "$T/run/env" ] && break; sleep 1; done
  cat "$T/run/env" ;;
run)
  shift
  [ -f "$T/run/env" ] || { echo "not started" >&2; exit 2; }
  unset DISPLAY WAYLAND_DISPLAY DBUS_SESSION_BUS_ADDRESS XAUTHORITY
  set -a; . "$T/run/env"; set +a
  [ "$WAYLAND_DISPLAY" = ms-office-test ] || { echo "refusing: not the test display" >&2; exit 3; }
  case $DISPLAY in "" | :0 | :1) echo "refusing DISPLAY=$DISPLAY" >&2; exit 3 ;; esac
  export MS_OFFICE_CONF=$T/env XDG_CONFIG_HOME=$T/cfg
  exec "$@" ;;
shot)
  "$0" run spectacle -b -n -f -o "${2:?file.png}" ;;
stop)
  # Ends only what this script started: processes carrying the private bus address, and the copy's wineserver
  a=$(sed -n 's#^DBUS_SESSION_BUS_ADDRESS=unix:path=\([^,]*\).*#\1#p' "$T/run/env" 2>/dev/null)
  pids=$(cat "$T/run/session.pid" 2>/dev/null || true)
  # dbus-daemon has no bus address in its own environment; everything start launched carries XDG_CONFIG_HOME=$T/cfg
  for p in $(pgrep -u "$(id -u)"); do
    [ "$p" = $$ ] && continue
    e=$(tr '\0' '\n' <"/proc/$p/environ" 2>/dev/null) || continue
    if grep -qxF "XDG_CONFIG_HOME=$T/cfg" <<<"$e" || { [ -n "$a" ] && grep -qF "DBUS_SESSION_BUS_ADDRESS=unix:path=$a" <<<"$e"; }; then
      pids="$pids $p"
    fi
  done
  # shellcheck source=/dev/null
  . "$T/env" 2>/dev/null || true
  r=${TUXOFFICE_SYSTEM_RUNNER:-/usr/lib/tuxoffice/runner}
  WINEPREFIX=$T/prefix "$r/bin/wineserver" -k 2>/dev/null || true
  # shellcheck disable=SC2086
  [ -n "${pids// /}" ] && kill $pids 2>/dev/null || true
  rm -f "$T/run/env" "$T/run/session.pid"
  echo "stopped:$pids" ;;
clean)
  # The copy holds the Office sign-in tokens: delete it when testing is done
  "$0" stop; rm -rf "$T"; echo "removed $T" ;;
*)
  sed -n '2,3p' "$0"; exit 2 ;;
esac
