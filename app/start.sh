#!/bin/sh
. "$1/helpers.sh" "$0" "$1"
set -eu

APP_PATH=$(readlink -f "$APP_PATH")
DATA_DIR="$(dirname "$APP_PATH")/_FileBrowserQuantum"
PID_FILE="$APP_PATH/service.pid"
BIN="$APP_PATH/bin/filebrowser"

umask 077

# Check for an existing instance of this application.
for pid in $(pidof filebrowser || true); do
    if [ "$(readlink "/proc/$pid/exe" 2>/dev/null || true)" = "$BIN" ]; then
        echo "$pid" > "$PID_FILE"
        log "File Browser Quantum already running: $pid"
        exit 0
    fi
done

rm -f "$PID_FILE"

cd "$DATA_DIR"

if ! /usr/bin/sudo -n -u nobody -- sh "$APP_PATH/update_sources.sh"; then
    log "WD share discovery or administrator synchronisation failed; startup aborted"
    exit 1
fi
log "WD share sources and administrator scopes updated"

/usr/bin/sudo -n -u nobody -- sh -c \
    'exec "$1" --config config.yaml --no-input >> filebrowser.log 2>&1' \
    sh "$BIN" </dev/null &

launcher=$!

# Wait for the actual FileBrowser process.
i=0
while [ "$i" -lt 10 ]; do
    for pid in $(pidof filebrowser || true); do
        if [ "$(readlink "/proc/$pid/exe" 2>/dev/null || true)" = "$BIN" ]; then
            echo "$pid" > "$PID_FILE"
            log "File Browser Quantum started: $pid"
            exit 0
        fi
    done

    kill -0 "$launcher" 2>/dev/null || break
    sleep 1
    i=$((i+1))
done

log "File Browser Quantum failed to start"
exit 1
