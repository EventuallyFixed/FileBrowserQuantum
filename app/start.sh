#!/bin/sh
. "$1/helpers.sh" "$0" "$1"
set -eu
DATA_DIR="${APPS_PATH}/_FileBrowserQuantum"
PID_FILE="$APP_PATH/service.pid"
if [ -f "$PID_FILE" ]; then
    pid=$(cat "$PID_FILE")
    case "$pid" in ''|*[!0-9]*) exit 1;; esac
    if kill -0 "$pid" 2>/dev/null; then
        log "Existing service PID is active; refusing duplicate start"
        exit 0
    fi
    rm -f "$PID_FILE"
fi
cd "$DATA_DIR"
umask 077
/usr/bin/sudo -n -u nobody -- "$APP_PATH/bin/filebrowser" --config config.yaml --no-input >> "$DATA_DIR/filebrowser.log" 2>&1 </dev/null &
pid=$!
echo "$pid" > "$PID_FILE"
sleep 2
if ! kill -0 "$pid" 2>/dev/null; then
    rm -f "$PID_FILE"
    log "File Browser Quantum failed to start"
    exit 1
fi
log "File Browser Quantum launcher started: $pid"
