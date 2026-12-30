#!/bin/sh
# Starts lemond + tray + app for the Lemonade AppImage.
set -u

case "$0" in
  */*) SELF=$0 ;;
  *) SELF=$(command -v "$0" 2>/dev/null || printf '%s' "$0") ;;
esac
SELF_DIR=${SELF%/*}
[ "$SELF_DIR" = "$SELF" ] && SELF_DIR=.
BIN_DIR=$(CDPATH= cd -- "$SELF_DIR" && pwd)
APP_ROOT=$(CDPATH= cd -- "$BIN_DIR/.." && pwd)

HOST="${LEMONADE_HOST:-127.0.0.1}"
PORT="${LEMONADE_PORT:-13305}"
DATA_ROOT="${LEMONADE_DATA_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/lemonade}"

# wildcard bind is reached over loopback
case "$HOST" in
  0.0.0.0|::|"") CONNECT=127.0.0.1 ;;
  *) CONNECT="$HOST" ;;
esac
HEALTH="http://$CONNECT:$PORT/api/v1/health"

# Wire any installed backend extensions onto the environment so the server can
# discover and launch them.
for d in "$APP_ROOT"/extensions/backends/*/; do
  [ -d "$d" ] || continue
  d="${d%/}"
  [ -d "$d/bin" ] && export PATH="$d/bin:$PATH"
  [ -d "$d/lib" ] && export LD_LIBRARY_PATH="$d/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  # a backend bundling the XRT runtime (e.g. RyzenAI/NPU) ships lib/xrt
  [ -e "$d/lib/xrt" ] && export XILINX_XRT="$d"
done

# If the first argument is a command in PATH, execute it directly.
if [ $# -gt 0 ] && command -v "$1" >/dev/null 2>&1; then
  exec "$@"
fi

# second launch / deep link: forward to the running app, then exit
LOCK="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/lemonade/supervisor.lock"
mkdir -p "${LOCK%/*}"
exec 9>"$LOCK"
flock -xn 9 || exec "$BIN_DIR/lemonade-app" "$@"

LEMOND_PID=""
TRAY_PID=""
APP_PID=""

# start bundled lemond unless one is already reachable
if [ "${LEMONADE_FORCE_BUNDLED:-${LEMONADE_FLATPAK_FORCE_BUNDLED:-0}}" = 1 ] || \
   ! curl -sf --max-time 0.5 "$HEALTH" >/dev/null 2>&1; then
  mkdir -p "$DATA_ROOT"
  "$BIN_DIR/lemond" "$DATA_ROOT" --port "$PORT" --host "$HOST" &
  LEMOND_PID=$!
  i=0
  while [ "$i" -lt 30 ]; do
    curl -sf --max-time 0.5 "$HEALTH" >/dev/null 2>&1 && break
    sleep 0.5
    i=$((i + 1))
  done
fi

# only stop a lemond we started
cleanup() {
  [ -n "$APP_PID" ] && kill "$APP_PID" 2>/dev/null
  [ -n "$TRAY_PID" ] && kill "$TRAY_PID" 2>/dev/null
  if [ -n "$LEMOND_PID" ]; then
    curl -sf --max-time 5 -X POST "http://$CONNECT:$PORT/internal/shutdown" >/dev/null 2>&1
    kill "$LEMOND_PID" 2>/dev/null
  fi
  return 0
}
trap 'exit' INT TERM HUP
trap cleanup EXIT

"$BIN_DIR/lemonade-tray" --host "$HOST" --port "$PORT" &
TRAY_PID=$!
"$BIN_DIR/lemonade-app" "$@" &
APP_PID=$!

# tray-anchored: window can close without stopping the server; no tray -> app-anchored
sleep 1
if kill -0 "$TRAY_PID" 2>/dev/null; then
  wait "$TRAY_PID"
else
  TRAY_PID=""
  wait "$APP_PID"
fi
