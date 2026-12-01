#!/bin/sh
. "$1/helpers.sh" "$0" "$1"
set -eu

APP_PATH=$(readlink -f "$APP_PATH")
PID_FILE="$APP_PATH/service.pid"
BIN="$APP_PATH/bin/filebrowser"

for pid in $(pidof filebrowser || true); do
    if [ "$(readlink "/proc/$pid/exe" 2>/dev/null || true)" != "$BIN" ]; then
        continue
    fi

    kill -TERM "$pid"

    i=0
    while [ "$(readlink "/proc/$pid/exe" 2>/dev/null || true)" = "$BIN" ]; do
        if [ "$i" -ge 20 ]; then
            log "Service did not stop; refusing forced termination"
            exit 1
        fi

        sleep 1
        i=$((i+1))
    done
done

rm -f "$PID_FILE"
log "File Browser Quantum stopped"
