# FileBrowserQuantum for WD My Cloud OS5

Development wrapper for upstream File Browser Quantum v2.1.0-stable (487e52a), initially targeting WD My Cloud EX4100 (armhf).

Defaults (v0.3.2): HTTPS port 8643, runtime user nobody, file mode 0664 and directory mode 0775, automatically discovered WD shares, persistent data in Nas_Prog/_FileBrowserQuantum. The official ARMv7 executable must be decompressed with UPX on the build host before packaging. No source compilation is required.

Status: development; v0.3.1 fresh installation, upgrade and restart validated on EX4100. Quantum accounts are independent of WD accounts. Basic per-user source isolation verified; comprehensive symlink handling and SMB interoperability remain to be validated. Do not expose the development service to the Internet.

## v0.1.1 development baseline

Tested on WD My Cloud EX4100 (OS5, ARMv7/armhf) on 1 December 2026. Upstream File Browser Quantum v2.1.0-stable (487e52a), unpacked executable.

Confirmed: package installation, Dashboard icon and Configure redirect, administrator login and password change, file creation/deletion, execution as nobody (UID 501, GID 1000), Dashboard start/stop with revised scripts, upgrade from v0.1.0 retaining configuration and SQLite database, and automatic startup after reboot.

Default source: `/shares/Public`. HTTP port 8080; do not expose to the Internet. HTTPS, per-user filesystem isolation, symlink handling, SMB interoperability, uninstall, post-upgrade password login and packaged v0.1.1 shutdown remain to be verified. Log ownership migration from an untouched v0.1.0 was not independently tested.

### Locally built v0.1.1 package checksums (SHA-256)

```
5b698f8a688565c2027e0bb30d89b14e0358968768eb2a222a0caeca360e0a7a  FileBrowserQuantum_0.1.1_WDMyCloudEX4100.bin
b176b350bb3c57c541ffd2321364c553e7318efc726187ad4fba1609d357ba0d  FileBrowserQuantum_0.1.1_armhf.tar.gz
```

## v0.2.0 HTTPS development update

Native HTTPS on port 8643 was manually validated on EX4100. Initialization generates a device-local RSA 2048-bit SHA-256 self-signed certificate (3653 days), with hostname and detected IPv4 addresses, as nobody. Existing certificate pairs are retained; incomplete or invalid pairs fail initialization. The known legacy HTTP configuration is migrated with a backup; custom TLS or port settings require manual review. The Dashboard redirects to HTTPS port 8643. Browser trust must be established separately. Certificates are not shipped in packages. Automatic certificate generation and standard HTTP-to-HTTPS migration passed isolated tests of the installed initialization block on EX4100. Upgrade from v0.1.1 with existing HTTPS settings, certificate retention (matching modulus, dates and SANs), graceful shutdown, HTTPS startup, Dashboard access and reboot operation were confirmed. Full fresh installation and end-to-end upgrade from HTTP-only settings were not tested. OpenSSL random seed file warnings are non-fatal; WD-managed directories remain unchanged.

### Locally built v0.2.0 package checksums (SHA-256)

```
c5322ccbe8f7a290152c287c5e8e8dda2040bfa4295d821aa72c5a2acb719dbf  FileBrowserQuantum_0.2.0_armhf.tar.gz
17163f5935ecafa6c2c0343468619815baf64c09343a6af1eb42a934aaf7c6d3  FileBrowserQuantum_0.2.0_WDMyCloudEX4100.bin
```

## v0.3.0 development update

At startup, discover WD Samba shares using testparm as nobody and regenerate the standard server.sources block. Only matching /shares symlinks to named directories under /mnt/HD/HD_a2 are accepted; volume roots, hidden shares and Nas_Prog are excluded. All generated sources use defaultEnabled: false and read/download defaults. Quantum accounts remain independent of WD SMB permissions. Custom source settings are replaced. Discovery failure aborts startup. Isolated discovery and unchanged-file repeat tests passed on EX4100; administrator access, user assignment preservation, source removal/addition and failure handling remain unverified. Quantum administrators are intended to have access to all discovered shares, including private shares and backup/application data shares. Do not expose to the Internet.

## v0.3.1 development update

Exclude Samba shares marked `fruit:time machine = yes` regardless of name. Before starting Quantum, synchronise both administrator scope structures in SQLite using the same validated share list, granting full root-scope permissions. Ordinary user records and other administrator settings are retained. The user record version is unchanged. This depends on the upstream v2.1.0 database format. On fresh installation, synchronization is deferred until the database exists (next restart). Quantum itself initializes administrator access and sidebar links correctly on the tested fresh installation. The database transaction and configuration replacement are separate operations. Integrated package testing passed on EX4100. WD Samba configuration is not modified.

Administrator sidebar links are also synchronized at startup: missing root links are appended, obsolete source links and duplicate root links removed, and existing valid links and non-source links retained. Ordinary users use Quantum's native sidebar behavior, confirmed by assigning Public to TestUserA. Integrated sidebar synchronization passed on the NAS, including repeated Dashboard stop/start.

### v0.3.1 validation (1 December 2026)

EX4100: installer integrity, upgrade from v0.3.0, existing database retention, five eligible shares, Time Machine exclusion, administrator full permissions and sidebar links, ordinary user Public-only access, HTTPS and repeated Dashboard stop/start passed. A fresh installation with previous persistent data moved aside created a new database and TLS setup, and native administrator initialization exposed all five sources without manual assignment. Subsequent stop/start passed. Test data and temporary areas were removed. Dynamic WD share addition/removal and discovery failure scenarios have not been tested end to end.

### Locally built v0.3.1 package checksums (SHA-256)

```
0ff9c3f074d46a388c7a4b4e01401776abafa033a8c339055458e44d59bcf03b  FileBrowserQuantum_0.3.1_armhf.tar.gz
e7be776278951096fdebbf4b765b57915f790d1934f0cb7c0576ae7bbfe7861a  FileBrowserQuantum_0.3.1_WDMyCloudEX4100.bin
```

## v0.3.2 development update

Use native Quantum filesystem creation settings `createFilePermission: "664"` and `createDirectoryPermission: "775"`. Manual configuration on EX4100 confirmed both modes and SMB editing/creation in Quantum-created files/directories. Existing installations receive missing settings in standard block-style YAML during initialization, preserving explicit values and leaving nonstandard filesystem blocks untouched. A configuration backup is retained if migration changes the file. Existing filesystem objects are not modified. Quantum continues to run as nobody:share; NAS and Quantum accounts remain independent and no per-user Linux identity mapping is provided. Integrated package upgrade, existing configuration retention, isolated automatic migration, custom permission preservation, partial migration, repeated migration and post-upgrade functional checks passed on EX4100 on 2 December 2026. Nonstandard YAML and a complete fresh v0.3.2 installation were not tested.

### Locally built v0.3.2 package checksums (SHA-256)

```
e87b0f43064f89a242bac843931ca49e2689b5d099315c7e557505f0a9440a98  FileBrowserQuantum_0.3.2_armhf.tar.gz
dc391df47703529f56352d9fa1b6e2b3688c30e095b92ec0e7004b2fbf974637  FileBrowserQuantum_0.3.2_WDMyCloudEX4100.bin
```
