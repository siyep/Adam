[简体中文](/README.md) | [English](/README.en.md)

# Adam VPS Manager (v9.9)

## One-line Install

```sh
curl -fsSL https://raw.githubusercontent.com/siyep/Adam/main/install.sh | sudo bash
```


[![Release v9.9](https://img.shields.io/badge/release-v9.9-blue)](https://github.com/siyep/adam/releases/tag/v9.9)

Adam is a static Go VPS manager for Linux with an interactive menu, CLI subcommands, and declarative `adam apply` profiles. It installs, hardens, and maintains **Nowhere v3.6.1 (NW3)**, **Snell v6**, **Xray (SS2022 / VLESS REALITY / XHTTP / dokodemo-door)**, **Realm**, and **Domain Reverse Proxy (Caddy / Cloudflare Tunnel)** — together with unified certificate/port/service registries, UFW / `firewalld`, Fail2ban, system & network tuning, encrypted backup/restore, alert notifications, multi-client config export, and two-stage self-healing maintenance.

The interactive UI and CLI support both **Simplified Chinese** and **English** (`adam lang zh` / `adam lang en`, `adam --lang en ...`, or `ADAM_LANG=en adam`).

### Uninstall Adam

Run `sudo adam uninstall-script` in a terminal or choose **11) Uninstall Adam**. Review the firewall and credential cleanup choices, choose whether to purge `/etc/nowhere`, and confirm. Adam stops and removes its managed services before removing its own commands and timers. Nowhere menu option 16 removes the Nowhere service and keeps Adam.

---

## Quick Start & Upgrade

### Install v9.9

Download the binary for your architecture from [public releases](https://github.com/siyep/adam/releases). For Linux systems other than amd64, replace `amd64` with `arm64`, `386`, or `arm`. Installation and updates require `SHA256SUMS` and a matching SHA-256 checksum.

```sh
(
  set -eu
  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  cd "$work"
  asset=adam-linux-amd64
  base=https://github.com/siyep/adam/releases/download/v9.9
  curl --proto '=https' -fsSL "$base/$asset" -o "$asset"
  status=$(curl --proto '=https' -sSL "$base/SHA256SUMS" -o SHA256SUMS -w '%{http_code}')
  case "$status" in
    200) awk -v n="$asset" '$2==n || $2=="*"n {print $1 "  " n}' SHA256SUMS | sha256sum -c - ;;
    *) echo "SHA256SUMS HTTP $status" >&2; exit 1 ;;
  esac
  mv "$asset" adam-core
  chmod +x adam-core
  sudo ./adam-core install-core --dir /usr/local/bin --tag v9.9
) &&
sudo adam menu
```

### Build and install locally

```sh
go -C core run ./cmd/repotool build /tmp/adam-build
sudo /tmp/adam-build/adam-bootstrap-linux-amd64 --from-local /tmp/adam-build/adam-linux-amd64
sudo adam menu
```

### Upgrade

Older versions still query the private repository. Install v9.9 using the steps above once. Subsequent runs of `sudo adam update-script` update from `siyep/adam` and keep the previous binary for rollback.

Use `--non-interactive` or `adam apply <profile.env|--env> [--dry-run]` for automated provisioning.

---

## Requirements

| Item | Requirement |
| --- | --- |
| OS & Init | Debian 11+ / Ubuntu 20.04+ (`apt`), RHEL / Rocky / Alma / Fedora (`dnf`/`yum`, auto-EPEL), or Alpine (`apk`); supports `systemd`, OpenRC, and non-systemd containers (cron fallback) |
| Architecture | `adam-core` builds for `x86_64`, `arm64`, `i386`, and `armv7l`. Component availability depends on upstream releases. |
| Privileges | `root` (`--version`, `--help`, and `caps` work without `root`) |
| Network | HTTPS access to GitHub and `dl.nssurge.com` (for installation & auto-updates) |
| Optional | Cloudflare API Token (for DNS-01 certificates / Tunnel), read-only `GITHUB_TOKEN` (raises GitHub API limit from 60/hr to 5000/hr) |

The XanMod kernel is `x86_64` only and cannot be used in container-based virtualization such as LXC or OpenVZ.

---

### Core versions and fleet management

**12) Core versions** manages Xray, Realm, Snell and Nowhere. Use `adam core set xray --tag v26.11.9`, `adam core list xray`, `adam core rollback xray --index 1` (or 2) and `adam core unlock xray`. Set up the Nowhere role first. For Snell supply `--sha256` with the trusted SHA-256 of the extracted executable. A pin suppresses automatic upgrades. Xray tests the current configuration using the candidate. The version manager smoke-tests the other cores in an isolated Linux network namespace, so an unavailable namespace blocks replacement. Snapshots in `/var/lib/adam/core-history` contain credentials, configuration and binaries, including Xray geo data. Protect this directory.

**Certificates.** With Cloudflare DNS-01, add `--wildcard example.org` to Portal installation or Xray TLS node creation for both example.org and *.example.org. Supply the actual host as the node domain. Reuse checks the SAN, key and at least 15 days of remaining validity across Certbot lineages. `adam status --json` and `adam doctor --json` expose `certificates[].days_left` without certificate paths or keys.

**13) Fleet management and backups** uses SSH public keys on port 60000 by default. Install Adam on each target and verify known_hosts first. No SSH agent, forwarding or new daemon is needed. Inventory defaults to `~/.config/adam/fleet.json` (0600). Use `--inventory` for another private file. The primary needs SSH and write access to the output directory.

```text
adam fleet add --node edge --host edge.example.org --identity /root/.ssh/id_ed25519
adam fleet add --node exit --host exit.example.org --identity /root/.ssh/id_ed25519 --via edge
adam fleet list
adam fleet status
adam fleet doctor
adam fleet upgrade --canary-only --yes
adam fleet upgrade --canary --yes
adam fleet export --out ./new-profiles
adam fleet backup --config /root/r2.json
adam fleet objects --node edge --config /root/r2.json
adam fleet download --object OBJECT --out ./new.tgz --config /root/r2.json
adam fleet restore --node exit --object OBJECT --new-ip 203.0.113.42 --config /root/r2.json --yes
adam fleet schedule --hour 3 --config /root/r2.json --yes
```

Use `edit` with the same fields as add, or `remove --node NAME`. Use `--canary-only` to stop after the first node for observation. With `--canary`, every upgrade captures its own baseline and checks doctor before continuing. Errors stop the rollout. Offline export writes four private profiles, including credentials. The first compatible relay entry supplies the hop for Surge, Mihomo and sing-box. Unsupported chains are omitted. Egern 2.22.0+ supports Shadowsocks and Snell v1–v6. For Snell v6, the exported `mode` must match the server (`default`, `unshaped` or `unsafe-raw`). Each `prev_hop` points to the first compatible Egern entry on the preceding relay. If a relay has no compatible entry, Adam skips dependent nodes and warns.

The 0600 R2 JSON file holds Account, Bucket, Prefix, Access, Secret, Passphrase (at least 16 bytes) and Keep (default 7 per node). Environment overrides are R2_ACCOUNT_ID, R2_BUCKET, R2_PREFIX, R2_ACCESS_KEY_ID, R2_SECRET_ACCESS_KEY, ADAM_BACKUP_PASSPHRASE and R2_KEEP. Use absolute paths and a self-contained file for root cron in /etc/cron.d (hour -1 removes the job). Keep a separate copy of the passphrase. The primary streams version 1 AES-256-GCM frames bound to the source name and object. Unversioned development archives are incompatible. Download decrypts to a new 0600 file. Restore replaces target settings. Local `adam restore FILE --new-ip IP` remaps public IPs and interface bindings and installs missing cores for the target architecture. Use `--non-interactive --yes` only after checking the destination.

Fleet archives are limited to 512 MiB before encryption. Repeated and leading/trailing slashes in R2 prefixes are normalized. For migration, supply a public address. Adam protects the SSH session and live listeners, and syncs firewalld rules in the destination interface’s zone. Verify SSH access on the new host before migration.

Backups contain configuration only. Existing native executables are retained. Missing cores use target-architecture packages with recorded versions where available (Xray uses its installer channel). Check old configuration compatibility before restoring. If the old build is unavailable, install a compatible native build first. Snell publishes no trusted SHA-256. Automatic provisioning uses the normal HTTPS, archive, architecture and version checks and records a local audit hash. For strict verification, preinstall with `adam core set snell --tag VERSION --sha256 HASH` using a trusted digest of the **target architecture’s extracted executable**. Never reuse a different architecture’s digest.

**Xray core options.** Update global settings with `adam xray options --json '{"loglevel":"warning","domainStrategy":"AsIs","udp":true,"fragment":false,"noise":false,"mux":0,"dns":{"servers":["1.1.1.1"],"queryStrategy":"UseIP","disableCache":false},"sockopt":{"tcpKeepAliveIdle":60,"tcpFastOpen":false}}'`. Mux requires a non-Vision VLESS outbound. Managed exit routing retains control of DNS. Sniffing applies to all nodes. Add `"sniffing":{"enabled":true,"destOverride":["http","tls","quic"],"routeOnly":true}` to the same JSON object. UDP controls default direct traffic only. Residential and CN blocking rules take priority. Omitted keys stay unchanged. Use false or zero to disable, null to remove one option, or `--reset` to clear all. Client links stay unchanged.

## Main Menu

```
── Protocols ──
1) Nowhere     Portal / Egress: install, configure, connection info, certificates, versions, repair
2) Snell v6    Install, multiple ports, follow official betas, health check, repair
3) Xray        SS2022 / VLESS: REALITY Vision, XHTTP REALITY/TLS/CDN, VLESS Encryption, hot-edit, dokodemo-door
── System & Forwarding ──
4) Script      Update this script (SHA-256 verified) / reinstall shortcuts
5) Firewall    ufw / firewalld: install, allow and remove ports, sync managed ports, enable / disable
6) Fail2ban    SSH brute-force protection: ban time, banned IPs, enable / disable
7) Tuning      TCP tuning (tcpfit) / Memory optimization / XanMod kernel / DNS / IPv4·IPv6 priority / disable IPv6 / SSH key login
8) Maintenance Two-stage watchdog / auto-updates / encrypted backup & restore / doctor / repair-all / notify / export
9) Realm       TCP/UDP/WS/WSS port forwarding, batch rules, TOML validation, export/import, repair
10) Proxy      Domain reverse proxy (Caddy auto-HTTPS multi-site & Cloudflare Tunnel)
11) Uninstall Adam
```

---

## Command-line Usage

```bash
adam                                       # open the main menu
adam --version                             # show the Adam version (non-root OK)
adam [--lang zh|en] [--yes] help           # list every subcommand
```

| Area | Examples |
| --- | --- |
| Nowhere | `adam nowhere` · `adam install` · `adam config` · `adam status` · `adam update` · `adam rollback` · `adam probe [--local]` · `adam migrate-tls2` · `adam nowhere-repair` |
| Snell | `adam snell` · `adam snell install` · `adam snell add-port` · `adam snell del-port 30002` · `adam snell health` · `adam snell repair` |
| Xray | `adam xray` · `adam xray add` · `adam xray edit [tag]` · `adam xray links` · `adam xray health` · `adam xray repair` · `adam xray fwd` |
| Realm & Proxy | `adam realm` · `adam proxy` · `adam caddy` · `adam tunnel` |
| Unified Subsystems | `adam certs [list\|check\|sync\|renew\|issue]` · `adam ports [list\|check\|sync]` · `adam caps [--json]` · `adam apply <profile.env\|--env> [--dry-run]` |
| Firewall & Fail2ban | `adam fw allow 443/tcp,8000-8100` · `adam fw sync` · `adam f2b bantime 1h` · `adam f2b banned` |
| Tuning | `adam tune tcp` · `adam tune xanmod` · `adam tune dns set` · `adam tune prefer ipv4` · `adam tune ipv6 off` |
| Ops & Maintenance | `adam repair` · `adam doctor [--json]` · `adam notify` · `adam export mihomo\|singbox\|surge` · `adam backup [--encrypt]` · `adam restore <file>` · `adam update-script` · `adam lang [zh\|en]` |

**Nowhere shortcuts**: `zt` (status) · `pz` (config) · `cxpz` (reconfigure) · `cq` (restart)

### Installing and migrating Xray nodes

For one VLESS or SS2022 client, use the Xray import menu or pass a JSON source to `add`, `edit` or `import`. Existing nodes stay unchanged until edited. Use a private file (0600), stdin (`-`), `env:VARIABLE`, `node:TAG`, a single Xray inbound or an Adam backup. Select one inbound with `--source-tag`. Never put a private key or password on the command line.

```console
adam --non-interactive xray import --credentials /root/node.json --tag migrated
adam xray add --type vision --credentials - --tag west --port 9443
adam xray edit west --credentials node:old --port 8443
adam xray import --credentials backup:/root/adam-backup.tgz --source-tag old --tag restored
```

A partial JSON object accepts `type`, `port`, `uuid`, `privateKey` (32 bytes, unpadded base64url), `shortIds` (array of even-length hex strings up to 16 digits), `dest` (host:port), `serverNames` (array), or SS2022 `method` and `password` (base64). CLI overrides include `--uuid`, `--short-ids`, `--server-names`, `--dest` and `--port`. Public keys are derived locally. Add generates missing keys. Edit retains unspecified credentials. Use the normal locked port checks and firewall sync. Supply transport and certificate options separately. Decrypt encrypted backups privately before selecting a node.

When entering a REALITY SNI or destination, Adam checks Cloudflare aliases, address ranges, AS13335 via Team Cymru DNS, and HTTPS headers. On a match, enter another name or cancel with 0. CLI requests fail unless you explicitly specify `--allow-cloudflare`. A Cloudflare target can expose a public relay. DNS changes, shared networks, blocked lookups and masked headers can cause false positives or missed detections.

### Automation and Realm relays

`adam status --json` and `adam doctor --json` return credential-free monitoring data with `schema_version: 1`. Doctor checks configured REALITY targets for TLS 1.3, HTTP/2, certificate validity, redirects and handshake latency. Only `adam doctor --nearby` tries additional public DNS answers for configured targets (serial, at most three, one second apart). No address range is scanned. `adam realm doctor` checks enabled TCP backends and reports connection RTT. UDP reachability is not inferred from TCP.

```console
adam --non-interactive realm add --listen 0.0.0.0:8443 --remote backend.example.org:443 --through 192.0.2.10 --send-proxy-version 2
adam export --format mihomo --raw --override-addr relay.example.org:8443
```

New Realm installations and version selections require **v2.9.6+** for the PROXY protocol memory leak fix. Existing pins are retained. New configurations specify `zero_copy = true` and `udp_timeout = 60` seconds. Realm v2.9.6 selects splice automatically for plain Linux TCP and handles WS/TLS/WSS separately. The setting does not force splice. Saved UDP timeouts are preserved. Paired IPv4 and IPv6 listeners sharing a port and protocol use `ipv6_only = true` on the IPv6 endpoint.

Enable `send_proxy` only for a backend configured to accept PROXY protocol, such as an Xray/REALITY inbound with PROXY support enabled. **Keep it off for Snell.** Adam rejects confirmed local Snell targets when adding, editing or importing rules. Check remote and unrecognized targets yourself.

Use a local source IP for `--through`. Enable PROXY v1/v2 only if the backend accepts it. The override replaces the primary endpoint, retaining SNI and separate download settings. **Exports contain credentials.** Keep SSH-collected output private. Raw Mihomo gives YAML list entries, Surge gives proxy lines and singbox gives a JSON array. Only supported node types are included.

### Server outbound routes

```console
adam xray outbound add --name home --domains example.org,geosite:youtube --file /root/upstream.json
adam xray outbound edit --name home --domains all --failure closed
adam xray outbound list
adam xray outbound doctor
adam xray outbound remove --name home
```

Use a 0600 JSON file or `--file -`. Example shape: `{"protocol":"socks","address":"PUBLIC_IP","port":1080,"user":"USER","password":"PASSWORD"}`. Use a distinct public upstream IP, never this host. Supported profiles include SOCKS5 (`socks`), HTTP (`http`), own `vless` nodes (`uuid`, `sni`, optionally REALITY `publicKey` and `shortId`), and one `wireguard`/WARP peer (`secretKey`, `publicKey`, `local` CIDR array, optional three-byte `reserved`). Protect unencrypted upstream connections with a trusted network.

Private-network and China block rules precede exit rules. Domain rules require a visible domain. Unmatched traffic stays direct unless covered by `all`. Matched traffic fails closed by default. **`--failure direct` can expose the server IP** when Xray's observatory detects failure. While routes exist, client DNS ports 53/853 are blocked, proxy domains are passed upstream, and WireGuard DNS uses 1.1.1.1 through the tunnel. Client-side DNS and DoH need separate controls. Doctor checks each upstream in isolation against api.ipify.org. Removal may restore direct access.

### Memory optimization

Open **Tuning → Memory optimization** immediately above XanMod. On 512 MiB–1 GiB hosts, optimize before installing a kernel. Review the status and preview before applying.

```console
adam tune memory status --json
adam tune memory apply --preset recommended --dry-run
adam tune memory apply --yes
adam tune memory apply --preset custom --swap-mb 1024 --zram-pct 50 --zram-algo auto --swappiness 60 --yes
adam tune memory resize --swap-mb 512 --yes
adam tune memory remove --yes
```

The recommended preset uses one zram device (half of RAM, 256–2048 MiB, priority 100, zstd → lz4 → lzo-rle → lzo) and `/swapfile.adam` (priority 10). The target is 1 GiB below 1800 MiB of usable RAM and 2 GiB otherwise. Existing disk swap counts toward the target. Use an explicit custom size to override it. The limit is 25% of available disk, reserving at least 15% of the volume or 1 GiB, whichever is larger. Round down to 64 MiB and skip disk swap below 256 MiB. Custom files use 256–2048 MiB in 64 MiB steps with at least 512 MiB left. Shrinking in place requires 512 MiB free upfront, or 768 MiB with a bridge. A temporary 256 MiB swap bridges a resize only when active pages exceed free zram capacity. Swapoff stops if usage exceeds 85% of available memory. No partition or provider `/swapfile` is modified. Only `--replace-existing` allows replacing an unmanaged `/swapfile.adam`, which is saved for removal.

Use `--preset disk` or `--preset zram` for a single tier. `--swap-mb 0` or `--zram-pct 0` disables that tier. Swappiness defaults to 60 with zram or 10 with disk alone. Adam temporarily disables zswap for zram. Adam defers zram if `/run/reboot-required.pkgs` lists a linux-image package or a vmlinuz symlink points to a newer kernel of the same flavor. For XanMod, Adam compares revision numbers numerically within the same architecture. A generic symlink does not block a running XanMod kernel. Before applying settings, Adam checks the running kernel for a zram device or a loadable module. If zram is unavailable, occupied or fails to load, the recommended preset falls back to disk with a warning. Explicit zram requests still require zram. The memory menu and `adam tune memory status` show the kernel type, zram availability and reason. Adding `--json` reports `kernel_type` (xanmod, generic, other or unknown), `zram_available` and `zram_reason` without loading modules. Changes require root and CAP_SYS_ADMIN and are blocked in containers even with this capability. Without systemd, zram, persistent THP settings and OOM protection are skipped. The optional `--with-earlyoom` requires an existing /usr/bin/earlyoom. No packages are installed.

Dedicated sysctl and THP settings and systemd OOM adjustments protect SSH and managed services without restarting them. Keep `/var/lib/adam/memory-state.json` private for rollback. Self-uninstall stops application services first and removes managed memory settings, including local edits. If the state is corrupt or swapoff is unsafe, Adam disables its memory units and prints manual cleanup guidance. If managed files such as `/etc/sysctl.d/99-z-adam-memory.conf` changed, review them before using `adam tune memory remove --force` to discard edits. Doctor and fleet report swap pressure, priority, kernel readiness, service health, live OOM scores and configuration drift. Fleet reports memory advisories without blocking upgrades. Keep `/swapfile.adam` and `/var/lib/adam/memory-backups` root-owned with modes 0600 and 0700 respectively. All four commands support credential-free `--json` (schema 1).

### SSH key login in Tuning

**Keep the current session and recovery console open.** Allow the new TCP port in the cloud security group first. Run `adam tune ssh` for listeners, socket/service state, effective authentication, key fingerprints and firewall status (`--status` for a report only). Choose 1 to change the port, 2 to disable passwords using an existing root key, 3 for both, 4 to view/import keys or 5 to restore a backup. Use port 22 or 1024–65535. Password login changes only with `--disable-password`. Key import alone takes effect immediately.

Paste an OpenSSH public key or use `--key-file PATH` or `--key-file -`. Accepted types are Ed25519, ECDSA P-256/384/521, security key Ed25519/ECDSA and RSA ≥2048. RSA below 3072 needs separate approval or `--allow-weak-key`. Restricted keys cannot be duplicated without their restrictions.

```console
adam --non-interactive --yes tune ssh --stage prepare --port 2222 --disable-password --key-file /root/admin.pub
ssh -o PreferredAuthentications=publickey -p 2222 root@SERVER_IP
adam tune ssh --stage commit --backup-dir /var/lib/adam/backups/ssh-TIMESTAMP-ID
adam tune ssh --rollback --backup-dir /var/lib/adam/backups/ssh-TIMESTAMP-ID
```

Preparation keeps the old ports and authentication, validates sshd, opens the new port and migrates socket activation to the SSH service when changing ports. In another terminal, verify real key login before typing `CONFIRM` or running the commit command with the printed backup directory. **Even --yes cannot commit automatically.** An independent systemd timer or OpenRC watchdog rolls back after about 180 seconds. Use the rollback command for manual recovery. Backup manifests under `/var/lib/adam/backups/ssh-*/` include file hashes, modes, unit state and network changes.

Commit verifies the final policy and listener. Add `--close-old-firewall-ports` at preparation to remove explicit old UFW/firewalld TCP port rules after verification. Review raw nftables/iptables deny policies first. SELinux port changes require semanage. Adam checks Include and Match rules, uses an early managed drop-in where applicable and refuses conflicting policies. Local banners cannot prove that the cloud network or your private key works.

### Optional REALITY server authentication

ML-DSA-65 post-quantum authentication is **off by default** for new Vision and XHTTP nodes using REALITY, including split routes. Add `--mldsa on` to `adam xray add` or enable it in the wizard. Existing nodes keep their settings. Use `adam xray edit TAG --mldsa on` or `--mldsa off` (edit menu → 6) and reimport the updated link. Disabling removes the server seed and verification key. Enabling adds a large verification key to the link and can cause handshake failures with some targets. This setting is independent of X25519MLKEM768.

### VLESS fallback for REALITY Vision

Fallback is off by default. After a successful REALITY handshake, Xray can forward a nonmatching VLESS first packet to a trusted plaintext TCP service. Ordinary browsers and failed REALITY handshakes still go to the [REALITY target](https://xtls.github.io/config/transports/reality.html). This option does not change that target, XHTTP routing, or client links and exports.

```console
adam xray add --type vision --tag web --port 443 --sni example.org --fallback 127.0.0.1:8080
adam xray edit web --fallback '[::1]:8081' --fallback-xver 1
adam xray edit web --fallback off
```

Use the Vision wizard or edit option **7**. Setting a destination replaces the fallback list. Omitting the flag preserves it on edit. Set `--fallback-xver` with the destination only when the receiver accepts PROXY protocol (0 off by default, 1 text, 2 binary). The Caddy shortcut uses enabled HTTP sites on loopback with xver 0. The original Host must match the site. Adam neither opens a firewall port nor manages the backend. Verify the backend separately.

### XHTTP split routing

In `adam xray add`, choose **3 → XHTTP CDN**. The default sends both directions through the CDN. Choose **2** at the route prompt to upload directly to the origin and download over HTTPS through the CDN. This reveals the origin address to anyone with the link. Use a client that supports Xray `downloadSettings` or Mihomo `xhttp-opts.download-settings`. Older clients can ignore the download route.

```text
adam xray add --type xhttp-cdn --domain cdn.example.com --client-port 443 --upload-host 192.0.2.9 --port 2053 --cert /etc/letsencrypt/live/cdn.example.com/fullchain.pem --key /etc/letsencrypt/live/cdn.example.com/privkey.pem
```

The origin IP or DNS-only hostname must accept direct connections on port 2053. Configure the CDN to forward requests from 443 to that same Xray listener, preserving the path and disabling caching and buffering. Both legs use the CDN hostname for SNI. Supply a certificate for that hostname trusted by clients. The automatic self-signed and plaintext origin modes remain available with split off. For `xhttp-tls`, the same CLI flags work when the domain is served by the CDN and the origin has a matching certificate.

New CDN/TLS nodes default to a 1,000,000-byte POST limit, a 20 ms minimum POST interval and a 30 s server interval for stream-up. To override values on creation, add `--xhttp-tuning '{"scMaxEachPostBytes":524288,"xmux":{"maxConnections":0,"maxConcurrency":12}}'`. Set exactly one connection or concurrency limit above zero. XMUX defaults to three connections, unlimited connection reuse count, 800 requests, 2,400 seconds of reuse and a 30-second keepalive. Reimport links after changing the port or rotating the path.

#### Two separate entries

In the XHTTP CDN wizard, options **3–6** select the upload and download entries in this order. The default remains unchanged.

| Route | Upload | Download | Public information in the link |
| --- | --- | --- | --- |
| `cdn-cdn` | CDN | CDN | Two HTTPS entries |
| `cdn-reality` | CDN | REALITY | Download address |
| `reality-cdn` | REALITY | CDN | Upload address |
| `reality-reality` | REALITY | REALITY | Both addresses |

```text
adam xray add --tag pair --type xhttp-cdn --route cdn-reality --domain edge.example.com --port 2053 --client-port 443 --download-host 192.0.2.9 --download-listen 8443 --sni target.example.com
adam xray relay pair
```

Replace the example addresses and use a REALITY target with TLS 1.3 and HTTP/2 on 443. The first command creates two RAW listeners on the same host. They terminate TLS or REALITY and forward to **one XHTTP inbound** over a Linux abstract Unix socket. Keep the same path, disable CDN caching and buffering, and forward each entry to the corresponding listener. Both legs use HTTP/2. A separate VPS can relay TCP to the main server. The second command prints a HAProxy example and makes no remote changes.

`--port` and `--download-listen` are distinct local ports. Set the public endpoints with `--upload-host`, `--client-port`, `--download-host` and `--download-port`. REALITY defaults to its listener port, CDN to 443. Use `--download-sni` for a different download hostname. CDN edges need trusted certificates. Configure the origin SNI to match `--domain` and use `--cert` and `--key` for strict origin verification. Dual REALITY needs no certificate and shares the key and short IDs across both entries.

Use Xray or Mihomo with XHTTP download support. Tested with Xray 26.11.9 and Mihomo 1.19.35. The exporter warns and skips paired nodes for sing-box and Surge, and for Mihomo when extra VLESS encryption or ML-DSA verification is enabled.

---

## Repository Structure & Development

The Go manager lives in `core/`. It owns the menu, service configuration, maintenance, certificates, backups, and live `adam apply`. Init systems, package managers, Certbot, and acme.sh run as external tools. Install acme.sh before using its DNS plugins. The optional TCPFit integration installs and invokes the upstream TCPFit program. Go renders OpenRC service declarations for `openrc-run` and crontab entries that call Adam directly.

- `core/cmd/adam/` contains the CLI and menus.
- `core/internal/` contains the protocol and shared system packages.
- `core/internal/i18n/en.tsv` provides the embedded Chinese and English message catalog.
- `core/contract/` runs the ten black-box suites with Docker on Debian 12, Rocky 9, and Alpine 3.22.
- `core/cmd/repotool/` builds binaries, checks formatting, and stages release assets including the v8.9 compatibility bridge.

```sh
go -C core run ./cmd/repotool lint
go -C core vet ./...
go -C core test -race ./...
go -C core run ./cmd/repotool build /tmp/adam-build
ADAM_CONTRACT_IMAGES="debian:12-slim rockylinux:9 alpine:3.22" go -C core test -count=1 -v -timeout=20m ./contract -run '^TestContracts$'
```

---

## File Locations

| Path | Contents |
| --- | --- |
| `/usr/local/bin/{adam,zt,pz,cxpz,cq}` | Entry points to `adam-core` |
| `/usr/local/bin/adam-core` | Static Go manager installed by the bootstrap |
| `/etc/nowhere/` | Nowhere configuration, keys, and certificates |
| `/etc/snell/` | Snell main configuration; extra ports under `ports/` |
| `/opt/adam-xray/`, `/etc/adam-xray/` | Isolated Xray binary, node configs, forwards, and certificates |
| `/etc/adam-realm/` | Realm merged TOML config and per-rule metadata |
| `/etc/adam-caddy/`, `/etc/adam-cloudflared/` | Caddy reverse proxy sites and Cloudflare Tunnel env |
| `/etc/adam/` | Maintenance config, language preference, alert notification config (`notify.env`, `0600`), tuning backups |
| `/var/log/adam-maintain.log` | Watchdog self-heal and auto-update event log (`0600`) |

---

## Notes

- **Nowhere v3.6.1 compatibility**: Both peers (Portal, Vector, Egress, share links, and `nowhere fingerprint`) must configure the exact same `morph`, `grade` (`core` default / `full`), and `cipher` (`aes` default / `chacha`) — there is no negotiation or fallback. Upstream `v3.6.0` introduced the UDP Socket Extension (breaking UDP wire compatibility with `v3.5.x` and earlier) and changed Morph defaults from `full` + `chacha` to `core` + `aes`; `v3.6.1` adds a per-Flow LRU cache for Direct UDP and interoperates with `v3.6.0`. Upgrade all peers together when crossing `v3.6.0`.
- **REALITY client compatibility**: Recent Xray versions require clients to offer `X25519MLKEM768` in the handshake (and optional ML-DSA-65 `pqv` verification); older clients may time out. Use a modern Xray-core client or pin an older version during Xray installation.
- **NTP Clock Sync**: REALITY enforces `"maxTimeDiff": 60000` (±60s). Check clock synchronization with `adam doctor`.
- **Cloud security groups**: The script manages the local firewall (`ufw` / `firewalld`) only; open ports in your cloud provider's security group separately.

---

## Acknowledgements

This project builds on or takes ideas from:

- [NodePassProject/Nowhere](https://github.com/NodePassProject/Nowhere) — Nowhere protocol
- [NodePassProject/Anywhere](https://github.com/NodePassProject/Anywhere) — Nowhere client
- [chikacya/nowhere-sh](https://github.com/chikacya/nowhere-sh) — Nowhere deployment script
- [Surge Snell](https://kb.nssurge.com/surge-knowledge-base/release-notes/snell) — Snell protocol
- [XTLS/Xray-core](https://github.com/XTLS/Xray-core) — Xray core
- [zhboner/realm](https://github.com/zhboner/realm) — Realm forwarder
- [caddyserver/caddy](https://github.com/caddyserver/caddy) & [cloudflare/cloudflared](https://github.com/cloudflare/cloudflared) — Reverse proxy & Tunnel
- [MHSanaei/3x-ui](https://github.com/MHSanaei/3x-ui) — Design reference for firewall, Fail2ban, and VLESS inbounds
- [Eric86777/vps-tcp-tune](https://github.com/Eric86777/vps-tcp-tune) — Design reference for Snell keep-alive and system tuning
- [Kylin010/tcpfit](https://github.com/Kylin010/tcpfit) — TCP tuning

## License

[AGPL-3.0](LICENSE)

## Disclaimer

This script is intended for learning and lawful use only. Please comply with the laws and regulations where you live. You are solely responsible for any consequences of using it.
