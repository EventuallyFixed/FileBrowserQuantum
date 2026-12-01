#!/bin/sh
. "$1/helpers.sh" "$0" "$1"
set -eu
umask 077
DATA_DIR="${APPS_PATH}/_FileBrowserQuantum"
[ ! -L "$DATA_DIR" ] || exit 1
mkdir -p "$DATA_DIR"
chown nobody "$DATA_DIR"
chmod 700 "$DATA_DIR"
[ -f "$APP_PATH/bin/filebrowser" ] || { log "Missing File Browser executable"; exit 1; }
chown root:root "$APP_PATH/bin/filebrowser"
chmod 755 "$APP_PATH/bin/filebrowser"
for script in "$APP_PATH"/*.sh; do
    chown root:root "$script"
    chmod 755 "$script"
done
if [ ! -e "$DATA_DIR/config.yaml" ]; then
    [ ! -L "$DATA_DIR/config.yaml" ] || exit 1
    /usr/bin/sudo -n -u nobody -- sh -c 'umask 077; set -C; cat > "$1"' sh "$DATA_DIR/config.yaml" < "$APP_PATH/config.default.yaml"
fi
# Migrate the root-owned v0.1.0 log without following links.
LOG_FILE="$DATA_DIR/filebrowser.log"
if [ -L "$LOG_FILE" ]; then
    log "Unexpected log symlink"
    exit 1
fi
if [ -f "$LOG_FILE" ]; then
    chown nobody:share "$LOG_FILE"
    chmod 600 "$LOG_FILE"
fi
log "FileBrowserQuantum runtime directory initialized"

[ "$APP_WEB_PATH" = /var/www/FileBrowserQuantum ] || exit 1
[ ! -L "$APP_WEB_PATH" ] || exit 1
umask 022
mkdir -p "$APP_WEB_PATH"
ln -sf "$APP_PATH/web/index.php" "$APP_WEB_PATH/index.php"
ln -sf "$APP_PATH/logo.svg" "$APP_WEB_PATH/logo.svg"
log "FileBrowserQuantum web path initialized"
