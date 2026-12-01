#!/bin/sh
. "$1/helpers.sh" "$0" "$1"
set -eu
PID_FILE="$APP_PATH/service.pid"
[ -f "$PID_FILE" ] || exit 0
pid=$(cat "$PID_FILE")
case "$pid" in ''|*[!0-9]*) exit 1;; esac
[ "$pid" -gt 1 ] || exit 1
if kill -0 "$pid" 2>/dev/null; then
    # sudo normally forwards SIGTERM to its child.
    # Verify the launcher or executable before signalling.
    exe=$(readlink "/proc/$pid/exe" || true)
    case "$exe" in /usr/bin/sudo|"$APP_PATH/bin/filebrowser") ;; *) log "Unexpected service PID"; exit 1;; esac
    if [ "$exe" = /usr/bin/sudo ]; then
        php -r '$a=explode("\0",file_get_contents("/proc/".$argv[1]."/cmdline")); exit(in_array($argv[2],$a,true)?0:1);' "$pid" "$APP_PATH/bin/filebrowser" || exit 1
    fi
    kill -TERM "$pid"
    i=0
    while kill -0 "$pid" 2>/dev/null && [ "$i" -lt 20 ]; do
        sleep 1
        i=$((i+1))
    done
    if kill -0 "$pid" 2>/dev/null; then
        log "Service did not stop; refusing forced termination"
        exit 1
    fi
fi
rm -f "$PID_FILE"
log "File Browser Quantum stopped"
