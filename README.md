# FileBrowserQuantum for WD My Cloud OS5

Development wrapper for upstream File Browser Quantum v2.1.0-stable (487e52a), initially targeting WD My Cloud EX4100 (armhf).

Defaults: port 8080, runtime user nobody, Public share only, persistent data in Nas_Prog/_FileBrowserQuantum. The official ARMv7 executable must be decompressed with UPX on the build host before packaging. No source compilation is required.

Status: development; v0.1.1 installer validated on EX4100. Quantum accounts are independent of WD accounts. Per-user source isolation, symlink handling, SMB interoperability and HTTPS remain to be validated. Do not expose the development HTTP service to the Internet.

## v0.1.1 development baseline

Tested on WD My Cloud EX4100 (OS5, ARMv7/armhf) on 1 December 2026. Upstream File Browser Quantum v2.1.0-stable (487e52a), unpacked executable.

Confirmed: package installation, Dashboard icon and Configure redirect, administrator login and password change, file creation/deletion, execution as nobody (UID 501, GID 1000), Dashboard start/stop with revised scripts, upgrade from v0.1.0 retaining configuration and SQLite database, and automatic startup after reboot.

Default source: `/shares/Public`. HTTP port 8080; do not expose to the Internet. HTTPS, per-user filesystem isolation, symlink handling, SMB interoperability, uninstall, post-upgrade password login and packaged v0.1.1 shutdown remain to be verified. Log ownership migration from an untouched v0.1.0 was not independently tested.

### Locally built v0.1.1 package checksums (SHA-256)

```
5b698f8a688565c2027e0bb30d89b14e0358968768eb2a222a0caeca360e0a7a  FileBrowserQuantum_0.1.1_WDMyCloudEX4100.bin
b176b350bb3c57c541ffd2321364c553e7318efc726187ad4fba1609d357ba0d  FileBrowserQuantum_0.1.1_armhf.tar.gz
```
