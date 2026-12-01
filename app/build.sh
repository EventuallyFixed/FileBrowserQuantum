#!/bin/bash
set -e
. "../build_helpers.sh"
trap 'restore_files' EXIT
test -x bin/filebrowser || { echo "Missing unpacked ARMv7 executable" >&2; exit 1; }
build WDMyCloudEX4100 armhf
