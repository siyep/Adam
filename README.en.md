# Adam VPS Manager

## One-line Install

```sh
curl -fsSL https://raw.githubusercontent.com/siyep/Adam/main/install.sh | sudo bash
```

Then run `adam menu`.

## Main Menu

1. Nowhere node management
2. Snell node management
3. Xray node management (SS2022 / VLESS REALITY / XHTTP)
4. Realm port forwarding
5. Domain reverse proxy (Caddy / Cloudflare Tunnel)
6. Certificate management
7. Firewall and Fail2ban
8. System network tuning
9. Backup and restore
10. Client export (Surge / Egern / Mihomo / sing-box)
11. Uninstall
12. Core version management
13. Fleet node management
14. Hy2+FEC node management

Bilingual UI: `adam lang zh` / `adam lang en`.

## Originality

This project is entirely original work. No third-party source code was copied or referenced. Closed-source distribution, compiled binaries only.

## Hy2+FEC Client

Download the Windows / macOS client from Releases (adam-windows-*.zip / adam-macos-*.zip, arm64 for Apple Silicon).
Enable FEC in adam menu item 14 on the server and export the hy2fec:// link, unzip the client, run the start script, choose 1 and paste the link. Point apps to SOCKS5 127.0.0.1:1080.
Standard clients such as Surge downgrade to plain hy2 without FEC.
