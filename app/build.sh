#!/bin/bash
. "../build_helpers.sh"
trap 'restore_files' EXIT

test -x bin/filebrowser || abort "Missing unpacked ARMv7 executable"
sha256sum -c filebrowser.sha256 || abort "Executable checksum mismatch"

build WDMyCloudEX4100 armhf

. "../build_helpers.sh"
