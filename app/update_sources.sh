#!/bin/sh
# Run as the FileBrowser runtime user, from its persistent data directory.
set -eu
umask 077
[ -f config.yaml ] && [ ! -L config.yaml ]
work=$(mktemp -d .sources.XXXXXX)
trap 'rm -rf "$work"' EXIT
testparm -s /etc/samba/smb.conf > "$work/samba"
# Only actual WD data shares, not global settings, printers or volume roots.
awk '
    function emit() {
        if (name != "global" && path == "/mnt/HD/HD_a2/" name &&
            name != "Volume_1" && name != "Nas_Prog" && name !~ /^\./ &&
            !timemachine) {
            if (name ~ /[[:cntrl:]\\"]/ || name ~ /\// || name == "") {
                failed=1; exit 1
            }
            print name
        }
    }
    /^\[/ {
        if (name != "") emit()
        name=substr($0,2,length($0)-2)
        path=""; timemachine=0
    }
    /^[[:space:]]*path = / {
        path=$0; sub(/^[[:space:]]*path = /,"",path)
    }
    tolower($0) ~ /^[[:space:]]*fruit:time machine[[:space:]]*=[[:space:]]*(yes|true|1)[[:space:]]*$/ {
        timemachine=1
    }
    END { if (!failed && name != "") emit() }
' "$work/samba" > "$work/names"
[ -s "$work/names" ]
LC_ALL=C sort -u "$work/names" > "$work/sorted"
while IFS= read -r name; do
    [ -L "/shares/$name" ] && [ -d "/shares/$name" ]
    [ "$(readlink -f "/shares/$name")" = "/mnt/HD/HD_a2/$name" ]
    printf '    - path: "/shares/%s"\n      name: "%s"\n      config:\n        defaultEnabled: false\n        defaultPermissions:\n          view: true\n          download: true\n' "$name" "$name"
done < "$work/sorted" > "$work/sources"
# Replace only the standard block-style server.sources section.
awk -v sourcefile="$work/sources" '
    /^server:[[:space:]]*$/ { server=1 }
    /^[^[:space:]#]/ && !/^server:[[:space:]]*$/ { server=0 }
    server && /^  sources:[[:space:]]*$/ {
        count++; print
        while ((getline line < sourcefile) > 0) print line
        close(sourcefile); skip=1; next
    }
    skip && /^  [^[:space:]#-]/ { skip=0 }
    skip && /^[^[:space:]#]/ { skip=0 }
    !skip { print }
    END { if (count != 1) exit 1 }
' config.yaml > "$work/config.yaml.tmp"
php "$(dirname "$0")/update_admin_scopes.php" filebrowser.sqlite "$work/sorted"
if ! cmp -s config.yaml "$work/config.yaml.tmp"; then
    mv "$work/config.yaml.tmp" config.yaml
fi
