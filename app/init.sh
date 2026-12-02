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
# Generate and migrate TLS settings as the runtime user, never as root.
if ! /usr/bin/sudo -n -u nobody -- sh -s "$DATA_DIR" "$(hostname)" "$(hostname -i)" <<'TLS_SETUP'
set -eu
umask 077
cd "$1"
host=$2
case "$host" in ''|*[!a-zA-Z0-9.-]*) exit 1;; esac
san="DNS:$host"
case "$host" in *.*) ;; *) san="$san,DNS:$host.local";; esac
for addr in $3; do
    case "$addr" in *:*) ;; *[!0-9.]*|'') ;; *) san="$san,IP:$addr";; esac
done

[ ! -L tls ] || exit 1
mkdir -p tls
chmod 700 tls
[ ! -L tls/cert.pem ] && [ ! -L tls/key.pem ] || exit 1
if [ ! -e tls/cert.pem ] && [ ! -e tls/key.pem ]; then
    work=$(mktemp -d tls/.generate.XXXXXX)
    trap 'rm -rf "$work"' EXIT
    RANDFILE="$work/.rnd" openssl req -x509 -nodes -newkey rsa:2048 \
        -sha256 -days 3653 -keyout "$work/key.pem" -out "$work/cert.pem" \
        -subj "/CN=$host" -addext "subjectAltName=$san"
    mv "$work/key.pem" tls/key.pem
    mv "$work/cert.pem" tls/cert.pem
    rm -rf "$work"
    trap - EXIT
fi
[ -f tls/cert.pem ] && [ -f tls/key.pem ] || exit 1
chmod 600 tls/cert.pem tls/key.pem
openssl x509 -in tls/cert.pem -noout -checkend 0
openssl rsa -in tls/key.pem -check -noout
[ "$(openssl x509 -in tls/cert.pem -noout -modulus)" = "$(openssl rsa -in tls/key.pem -noout -modulus)" ] || exit 1

# Only migrate the known legacy HTTP configuration. Do not rewrite custom YAML.
[ -f config.yaml ] && [ ! -L config.yaml ] || exit 1
work=$(mktemp -d .config.XXXXXX)
trap 'rm -rf "$work"' EXIT
awk '
    /^http:[[:space:]]*$/ { section=1; blocks++; print; next }
    /^[^[:space:]#]/ { section=0 }
    section && /^  port: 8080$/ {
        legacy++; print "  port: 8643"; print "  tlsCert: \"./tls/cert.pem\""; print "  tlsKey: \"./tls/key.pem\""; next
    }
    section && /^  port: 8643$/ { secure++ }
    section && /^  tlsCert:/ { cert++; if ($0 == "  tlsCert: \"./tls/cert.pem\"") certok++ }
    section && /^  tlsKey:/ { key++; if ($0 == "  tlsKey: \"./tls/key.pem\"") keyok++ }
    { print }
    END {
        if (blocks != 1 || !((legacy == 1 && secure == 0 && cert == 0 && key == 0) ||
            (legacy == 0 && secure == 1 && cert == 1 && key == 1 && certok == 1 && keyok == 1))) exit 1
    }
' config.yaml > "$work/config.yaml"
if ! cmp -s config.yaml "$work/config.yaml"; then
    if [ ! -e config.yaml.http-backup ] && [ ! -L config.yaml.http-backup ]; then
        (set -C; cat config.yaml > config.yaml.http-backup)
    fi
    mv "$work/config.yaml" config.yaml
fi
TLS_SETUP
then
    log "TLS initialization failed; check certificate pair and HTTP configuration"
    exit 1
fi
log "FileBrowserQuantum TLS initialized"

# Add missing creation defaults to the standard block-style configuration.
# Preserve explicit settings and leave nonstandard filesystem blocks untouched.
if ! /usr/bin/sudo -n -u nobody -- sh -s "$DATA_DIR" <<'PERMISSION_SETUP'
set -eu
umask 077
cd "$1"
[ -f config.yaml ] && [ ! -L config.yaml ]
work=$(mktemp -d .permissions.XXXXXX)
trap 'rm -rf "$work"' EXIT
awk '
    { lines[NR]=$0 }
    /^server:[[:space:]]*$/ { server=1; start=NR; servers++ }
    /^[^[:space:]#]/ && !/^server:[[:space:]]*$/ { server=0; fs=0 }
    server && /^  [^[:space:]#-]/ { fs=0 }
    server && /^  filesystem[[:space:]]*:/ {
        blocks++
        if ($0 ~ /^  filesystem:[[:space:]]*(#.*)?$/) {
            fs=1; header=NR
        }
    }
    fs && /^    createFilePermission[[:space:]]*:/ { file=1 }
    fs && /^    createDirectoryPermission[[:space:]]*:/ { dir=1 }
    fs && /^    [^[:space:]#]/ && $0 !~ /^    [a-zA-Z][a-zA-Z0-9]*[[:space:]]*:/ { custom=1 }
    END {
        if (servers != 1 || blocks > 1) exit 1
        for (i=1; i<=NR; i++) {
            print lines[i]
            if (blocks == 0 && i == start) {
                print "  filesystem:"
                print "    createFilePermission: \"664\""
                print "    createDirectoryPermission: \"775\""
            }
            if (blocks == 1 && i == header && !custom) {
                if (!file) print "    createFilePermission: \"664\""
                if (!dir) print "    createDirectoryPermission: \"775\""
            }
        }
    }
' config.yaml > "$work/config.yaml"
if ! cmp -s config.yaml "$work/config.yaml"; then
    if [ ! -e config.yaml.pre-permissions ] && [ ! -L config.yaml.pre-permissions ]; then
        (set -C; cat config.yaml > config.yaml.pre-permissions)
    fi
    mv "$work/config.yaml" config.yaml
fi
PERMISSION_SETUP
then
    log "Creation permission configuration migration failed"
    exit 1
fi
log "FileBrowserQuantum creation permission configuration initialized"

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
