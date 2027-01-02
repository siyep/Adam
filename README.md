# Adam VPS 一键管理脚本

## 一键安装

```sh
curl -fsSL https://raw.githubusercontent.com/siyep/Adam/main/install.sh | sudo bash
```

安装后运行 `adam menu` 进入主菜单。

## 主菜单

1. Nowhere 节点管理
2. Snell 节点管理
3. Xray 节点管理（SS2022 / VLESS REALITY / XHTTP）
4. Realm 端口转发
5. 域名反代（Caddy / Cloudflare Tunnel）
6. 证书管理
7. 防火墙与 Fail2ban
8. 系统网络调优
9. 备份与恢复
10. 客户端导出（Surge / Egern / Mihomo / sing-box）
11. 脚本卸载
12. 核心版本管理
13. 主节点管理
14. Hy2+FEC 节点管理

支持中英双语界面，`adam lang zh` / `adam lang en` 切换。

## 原创声明

本项目全部为原创内容，未引用或复制任何第三方项目源码。闭源分发，只提供编译好的程序。

## Hy2+FEC 客户端

Windows / macOS 客户端在 Release 下载（adam-windows-*.zip / adam-macos-*.zip，Apple Silicon 选 arm64）。
服务端 adam menu 菜单 14 开启 FEC 并导出 hy2fec:// 链接，解压客户端双击 start 脚本选 1 粘贴链接即可连接，应用设 SOCKS5 127.0.0.1:1080。
Surge 等标准客户端直连会自动降级为普通 hy2，无 FEC。
