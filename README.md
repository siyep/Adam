# Adam VPS 一键管理脚本（v9.9）

## 一键安装

```sh
curl -fsSL https://raw.githubusercontent.com/siyep/Adam-VPS-Manager/main/install.sh | sudo bash
```


[![Release v9.9](https://img.shields.io/badge/release-v9.9-blue)](https://github.com/siyep/adam/releases/tag/v9.9)

Adam 是面向 Linux VPS 的静态 Go 管理工具，提供交互菜单、命令行子命令和声明式 `adam apply`。它可安装、加固并维护 **Nowhere v3.6.1（NW3）**、**Snell v6**、**Xray（SS2022 / VLESS REALITY / XHTTP / dokodemo-door）**、**Realm 端口转发**、**域名反代（Caddy / Cloudflare Tunnel）**，并集成统一证书/端口/服务注册中心、UFW / `firewalld` 防火墙、Fail2ban、系统网络调优、加密备份恢复、告警推送、多客户端导出与两段式自愈维护。

内置中英双语界面与命令行（`adam lang zh` / `adam lang en`、`adam --lang en ...` 或 `ADAM_LANG=en adam`），自动化部署支持 `--yes` / `-y`、`--non-interactive`、`ADAM_ASSUME_YES=1` 与 `adam apply`。

### 卸载 Adam

在终端运行 `sudo adam uninstall-script`，或从主菜单选择 **11) 脚本卸载**。选择是否清理防火墙规则、Cloudflare 凭证和 `/etc/nowhere`，然后确认执行。Adam 会先停止并卸载受管服务，再删除自己的命令和定时任务。Nowhere 菜单第 16 项卸载 Nowhere 服务，并保留 Adam。

---

## 快速开始与升级

### 安装 v9.9

从 [公开发行页](https://github.com/siyep/adam/releases) 下载对应架构的二进制。以下示例适用于 Linux amd64，其他架构请将 `amd64` 改为 `arm64`、`386` 或 `arm`。安装和更新必须通过 SHA-256 校验，缺少 `SHA256SUMS` 时会终止。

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


### 升级

旧版仍指向已转私有的仓库，请先按上方步骤安装 v9.9。此后运行 `sudo adam update-script` 即可从 `siyep/adam` 原地更新，旧二进制会保留用于回滚。

自动部署可使用 `--non-interactive` 或 `adam apply <profile.env|--env> [--dry-run]`。

---

## 系统要求

| 项目 | 要求 |
| --- | --- |
| 系统与初始化 | Debian 11+ / Ubuntu 20.04+（`apt`）、RHEL / Rocky / Alma / Fedora（`dnf`/`yum`，自动引导 EPEL）、Alpine（`apk`）；支持 `systemd`、OpenRC 与无 systemd 容器（cron 兜底） |
| 架构 | `adam-core` 支持 `x86_64`、`arm64`、`i386` 与 `armv7l`。各组件的架构支持以其上游发布为准。 |
| 权限 | `root`（`--version`、`--help`、`caps` 无需 `root`） |
| 网络 | 能访问 GitHub、`dl.nssurge.com`（安装与自动更新需要） |
| 可选 | Cloudflare API Token（DNS-01 证书 / Tunnel）；只读 `GITHUB_TOKEN`（将 GitHub API 限额从 60 次/时提升至 5000 次/时） |

XanMod 内核仅支持 `x86_64` 且不能在 LXC / OpenVZ 等容器类虚拟化中使用。

---

## v9.9 更新内容

自更新与安装统一使用公开发行版的 `vX.Y` 标签和 `adam-linux-<arch>` 文件。

## v9.8 更新内容

- **Surge 导出新增 VLESS**：Surge 客户端配置导出新增 vision、xhttp-reality、xhttp-tls、xhttp-cdn 节点（此前仅 Snell/SS2022），映射 encryption、reality-mldsa65-verify、client-fingerprint（randomized/edge/ios 归一化为 chrome）；非法值整条跳过，不输出半截配置。

## v9.6 更新内容

- **Snell DNS stub 兜底**：新装时首个有效 nameserver 为回环 stub（如 `127.0.0.53`）则 Snell 上游默认 `8.8.8.8, 1.1.1.1`；新增端口继承主端口 DNS，手动 DNS 在安装/更新/修复时保留，非法上游（回环/未指定/组播）拒绝。

## v9.5 更新内容

**单向告警。** 在自动维护菜单选 23，从本机权限为 `0600` 的文件导入到 `/etc/adam/notify.json`。以下地址仅作示例。
```json
{"node_id":"edge","cooldown_hours":12,"channels":[{"kind":"webhook","url":"https://example.org/alerts"}]}
```
节点填别名。Telegram 填 `token` 和 `chat`，Bark 填 HTTPS 推送地址，ntfy 和 webhook 填 HTTPS 地址，可选 Bearer 令牌。凭证只存本机，不开放监听端口。自愈反复重启、证书续签失败或剩余不足 14 天、备份失败和巡检异常共用推送通道。冷却 6–24 小时，默认 12 小时。恢复通知附带抑制次数，测试不受冷却限制。状态文件 `/var/lib/adam/notify-state.json` 权限为 0600。

```text
adam notify status --json
adam notify test --json
adam integrity init --json
adam integrity verify --notify --json
adam doctor --smoke --json
adam fleet audit --baseline /etc/adam/fleet-baseline.json --nodes edge,exit --notify --json
adam fleet upgrade --core realm --version v2.9.7 --canary --canary-node edge --dry-run --json
adam export render --all --out ./profiles-new --json
adam fleet relink --node exit --new-ip 203.0.113.10 --json
```

**完整性与灰度。** 仅在可信机器上初始化。自动维护菜单 24 将 SHA-256 摘要及服务、cron、容器白名单保存到 `/var/lib/adam/integrity.json`，重新初始化会接受当前状态。校验只读。每台 Snell 目标机的 `/etc/adam/snell.sha256` 应填写可信的解压后可执行文件摘要，权限 0600。每日维护在已有基线和节点清单时执行巡检。可选的节点期望基线（0600）示例为 `{"versions":{"realm":"v2.9.7"},"zram":true,"realm_udp_timeout":60}`。先预演，再将 `--dry-run` 换成 `--yes` 执行，加 `--canary-only` 可只做试点。逐台验证完整性、版本和监听端口，失败即停。退出码 1 表示运行或 SSH 错误，2 为参数或权限错误，10 为漂移，11 为完整性异常，12 为回滚验证成功，13 为回滚失败。遇到 13 请检查 `alert_failed` 并立即人工介入。

**离线导出与迁移。** 输出目录须为新目录。单端可用 `--client surge|egern|mihomo|singbox` 替代 `--all`。可信本机模板 `--template` 必须保留 `{{.Body}}`，可使用 `{{.Client}}` 和 `{{.Count}}`。本机可用 `--override-addr host:port`，多机离线用 `--fragments DIR --inventory FILE`，将各机 `adam export --format FORMAT --raw` 结果保存为 `DIR/<别名>/{surge,mihomo,singbox}.raw`，权限 0600。Egern 复用 Surge 数据。JSON 仅返回路径、数量与摘要，成品含凭证，请妥善保管。

清单的 `Via` 描述客户端链路。实际 Realm 中转边另存于 `<清单路径>.relays.json`（0600），例如 `[{"from":"edge","to":"exit","rule":"001","target_host":"exit.example.org","target_port":443,"protocol":"xray","send_proxy":false}]`。填写真实规则 ID 和当前目标，Snell 禁开 PROXY。预览确认后再加 `--apply --yes --re-export`。恢复时指定 `--node` 和 `--new-ip` 后确认联动，自动化可显式加 `--relink`。先核实 SSH 主机密钥。

### 核心版本与主节点管理

**12）核心版本管理** 支持 Xray、Realm、Snell 和 Nowhere。示例为 `adam core set xray --tag v26.11.9`、`adam core list xray`、`adam core rollback xray --index 1`（或 2）、`adam core unlock xray`。Nowhere 须先配置角色。Snell 须用 `--sha256` 提供解压后可执行文件的可信摘要。锁定后跳过自动升级。Xray 使用候选核心测试现有配置，其他核心在独立 Linux 网络命名空间内短暂试运行，无法隔离时中止替换。请保护 `/var/lib/adam/core-history`，其中保存二进制、配置、凭证和 Xray 地理数据。

**证书。** 使用 Cloudflare DNS-01 时，Portal 安装或 Xray TLS 节点创建可加 `--wildcard example.org` 同时签发根域和 *.example.org。节点域名仍填实际主机名。复用时跨 Certbot 证书目录核对 SAN、私钥和至少 15 天有效期。`adam status --json` 和 `adam doctor --json` 的 `certificates[].days_left` 返回剩余天数，不含证书路径或密钥。

**13）主节点管理及备份** 默认走 SSH 60000 密钥登录。先在目标安装 Adam 并核对 known_hosts。无需 SSH agent、转发或新增常驻进程。清单默认为 `~/.config/adam/fleet.json`（0600），可用 `--inventory` 指定。主机需安装 SSH 客户端并能写入输出目录。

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

`edit` 使用与 add 相同的字段，删除用 `remove --node NAME`。`--canary-only` 只升级首台供观察。用 `--canary` 逐台执行，每台升级前记录运行状态，升级后检查 doctor，出错即停。离线导出生成四份含凭证的私密配置。Surge、Mihomo 和 sing-box 自动绑定中转首个兼容入口，缺少中转时跳过相关落地节点。Egern 2.22.0 及以上支持 Shadowsocks 和 Snell v1–v6。Snell v6 导出的 `mode` 须与服务端一致（`default`、`unshaped` 或 `unsafe-raw`）。多跳中转链通过 `prev_hop` 逐级绑定上一跳在 Egern 中的首个兼容条目。中转没有兼容条目时，Adam 跳过依赖它的节点并提示。

R2 私密 JSON 文件设为 0600，字段为 Account、Bucket、Prefix、Access、Secret、Passphrase（至少 16 字节）、Keep（每节点默认 7 份）。可通过 R2_ACCOUNT_ID、R2_BUCKET、R2_PREFIX、R2_ACCESS_KEY_ID、R2_SECRET_ACCESS_KEY、ADAM_BACKUP_PASSPHRASE、R2_KEEP 覆盖。root 定时任务依赖 /etc/cron.d，需绝对路径和完整配置文件，小时填 -1 取消。请另存口令。主节点上传前按 v1 格式用 AES-256-GCM 分块加密并绑定源节点及对象名，不兼容未带版本的开发期备份，下载时解密到新建的 0600 文件。恢复会覆盖目标配置。本地 `adam restore FILE --new-ip IP` 改写公网 IP、网卡绑定并按目标架构补装缺少的核心。确认目标后再用 `--non-interactive --yes`。

Fleet 归档加密前上限为 512 MiB。R2 前缀会合并重复斜杠并去掉首尾斜杠。迁移时请提供公网地址。Adam 保护当前 SSH 会话和实际监听端口，并按目标网卡所属区域同步 firewalld 规则。迁移前先确认新机可以通过 SSH 登录。

备份只含配置和凭证。目标机已有的本机核心会保留，缺失核心按目标架构安装，尽量使用记录的版本（Xray 走安装器通道）。先检查旧配置兼容性，旧版本不可用时请先安装兼容的本机核心。Snell 上游未发布可信 SHA-256。自动补装沿用 HTTPS、压缩包、架构及版本检查，记录本地审计摘要。如需严格校验，请先用 `adam core set snell --tag VERSION --sha256 HASH` 安装，摘要必须来自可信的**目标架构解压后可执行文件**，不能沿用另一架构的摘要。

**Xray 核心选项。** 全局设置示例为 `adam xray options --json '{"loglevel":"warning","domainStrategy":"AsIs","udp":true,"fragment":false,"noise":false,"mux":0,"dns":{"servers":["1.1.1.1"],"queryStrategy":"UseIP","disableCache":false},"sockopt":{"tcpKeepAliveIdle":60,"tcpFastOpen":false}}'`。mux 仅用于非 Vision 的 VLESS 出站，配置出口分流后由分流模块管理 DNS。嗅探设置对所有节点生效。将 `"sniffing":{"enabled":true,"destOverride":["http","tls","quic"],"routeOnly":true}` 加到同一个 JSON 对象。UDP 开关仅控制默认直连，不覆盖住宅出口与 CN 屏蔽。省略的选项保留原值，false 或 0 显式关闭，null 删除单项，使用 `--reset` 清除全局设置，分享链接不变。

## v9.3 更新内容

- **Snell v6 加固**：最新版发现改为以官方发布说明结果为起点二次探测，覆盖 `rc1` 与跨 patch 预发布、接受连字符 tag，并区分网络失败与 404，确保能拉到官方最新测试版/正式版。ARMv7 改为明确报错（官方 v6 已砍 `linux-armv7l`）。健康检查改用 `version.txt` 比版本并放宽超时。
- **Snell 更新安全**：新增 `SNELL_AUTO_UPDATE_POLICY`（`all` / `stable-only` / `notify-only`），向导里 beta 通道自动更新默认关，新大版本与预发布升级改为告警而非静默应用。`unsafe-raw` 默认只监听回环地址，公网监听需显式开启。
- **Snell 配置**：新增自定义 DNS 上游（`dns`）与 `egress-interface`（含 systemd/OpenRC 能力注入）、`--listen-host`，写配置时清除 legacy `obfs`/`ipv6` 字段，Surge 导出仅 v6+ 写 `mode=`，reuse/TFO 开关，多端口可原地改配，按端口看日志与 `SNELL_LOG_LEVEL`，深度健康检查，下载 SHA-256 改为 append-only 审计日志。
  - 新装时若 `/etc/resolv.conf` 中首个有效 nameserver 为回环地址（如 `127.0.0.53`），Snell 默认使用 `8.8.8.8, 1.1.1.1`，否则沿用系统解析。可用 `--dns-servers 9.9.9.9,1.1.1.1` 指定上游，填 `-` 或 `none` 使用系统解析。新增端口默认继承主端口 DNS。保留已有设置，不修改系统 DNS 文件。
- **Nowhere 跟随上游**：上游仍为 `v3.6.1`；分享链接始终显式写 `net=tcp`（UDP 原本已有 `net=udp`），对齐上游分享 URL 说明。

## v9.1 更新内容

- **全面跟进 Nowhere `v3.6.1`（`TARGET_NW_VERSION="v3.6.1"`）**：
  - 对齐上游 `v3.6.0+` 默认 Morph 配置：Portal/Egress 向导、Egress URL 解析与 `adam apply` 默认档位均更新为 `grade=core` + `cipher=aes`。
  - 服务端 URL（`portal://`、`vector://`、`egress://`、`nowhere fingerprint`）以及 `nowhere://` 分享链接、`anywhere://` 深链与二维码始终显式写出 `morph=1&grade=<grade>&cipher=<cipher>`（或 `morph=0`），彻底避免跨越 `v3.5.x` / `v3.6.x` 及新旧客户端时默认参数漂移。
  - 新增 `v3.6.0` 跨大版本安全护栏（UDP Socket Extension 线协议不兼容 + Morph 默认值切换）：自动更新禁止静默跨过 `v3.6.0`，交互式 `update` / `select-version` 会弹出对端确认，非交互升级需显式传入 `--peers-upgraded`，并补全中英双语 `v3.6.0` 与 `v3.6.1`（直连 UDP 每流 LRU 缓存）升级提示。
- **Nowhere 稳定性与体验修复**：
  - 修复 `config.txt` 与 `adam config` 中 Morph Prelude 始终显示为空（`MORPH_TCP_PRELUDE_VALUE` / `MORPH_UDP_PRELUDE_VALUE`）的问题；常用运维命令提示按 `systemd` / OpenRC / 容器环境自适应，区分无 init 环境下的 `adam logs` 报错提示。
  - 修复 `backup` / `restore` 校验白名单，支持备份与恢复 `acme.sh`（`letsencrypt-dns`）在 `/etc/nowhere/certs/<domain>/*.pem` 下的证书文件；向导与 ACME 流程增加 `acme.sh` 安装前置检查与安装引导。
  - 修复 Egress 模式下 `adam nowhere-repair` 丢弃 `EGRESS_HANDSHAKE_TIMEOUT` 的问题；`tls=1` 临时缺失指纹时不再丢弃全部链接，改为降级展示可用分享链接并给出告警。
  - 修复 Egress URL 解析与粘贴清洗为上游“首个有效重复参数生效”语义；修复 OpenRC 下 `adam doctor` 误报 `/etc/nowhere/.service.env`（`0640`）权限告警；为低权端口绑定/权限受限启动失败补充定向 root 回退；确保每日维护即使未配置通知器也会刷新 `tls=1` 指纹；补齐 `adam apply` 证书复用检查、Prelude/握手超时/监听地址字段以及沙盒预演布局一致性。

## v9.0 更新内容

- 双语菜单、协议安装、服务维护与 `adam apply` 现由原生 Go 管理器运行。
- 提供 Linux amd64、arm64、386 和 ARMv7 的静态 `adam-core` 与安装器。每个下载文件均提供对应的 SHA-256 校验值，发行版还提供 `SHA256SUMS` 汇总文件。
- v8.9 主机可通过过渡脚本原地升级。后续可通过 `adam update-script` 更新 Go 管理器，更新时会保留上一版二进制以便回滚。

## v8.9 更新内容

以下内容对应已发布的 v8.9。

- Nowhere Portal 向导持有维护锁时仍显示提示，带认证的 Vector SOCKS 输入不会回显。TLS=1 和 TLS=2 的连接报告包含实际的 Anywhere 分享与导入链接，并在信任参数齐全时输出已启用的 Vector 和 Egress 链接。
- systemd 上的 Bash 和 adam-core 共用 Portal 声明式部署流程。应用时校验公网地址与 TLS 证书，默认保留现有共享密钥，服务启动失败时返回错误。请先安装 Nowhere 二进制。本机 Egress 服务通过 `adam install-egress` 安装。
- 二进制安装与升级要求上游 SHA-256 校验值。Nowhere 通过同一次切换发布证书与私钥，服务激活失败时恢复原配置。

## v8.8 更新内容

v8.8 已合并至 `main`（`SCRIPT_VERSION="8.8"`、`CoreVersion="8.8-core"`、`TARGET_NW_VERSION="v3.5.0"`），包含 **三步核心升级** 与 **Nowhere v3.5.0 模块更新**：

- **第一步：安全、TLS 与保活全面加固（`C1–C2`、`H1–H17`）**：
  - **恢复期提权与符号链接漏洞修复（`C1`、`C2`）**：解包前通过 Python `tarfile` + 严格 Bash 兜底（`_restore_validate_archive`）与 `nowhere_env_safe` 拦截 `.env` 命令注入、危险 Fail2ban 指令（`action*`/`filter`/`logpath`）、`renewal-hooks/*`、`cert-sync.sh`、`renewal/*.conf` 钩子及 SUID/SGID/sticky 权限；`tar` 解包强制 `--no-same-owner --no-same-permissions`；符号链接仅允许规范化的 Let's Encrypt `live/*.pem -> ../../archive/*/*.pem`（根除 `//`、`/./`、`..` 与 ` -> ` 绕过）。
  - **TLS 与 ACME 证书可靠性（`H1–H7`）**：双栈 IPv4/IPv6 DNS 校验（移除仅 IPv4 的 `--http-01-address 0.0.0.0`）、原子证书校验同步（取消 `0600` 降级兜底）、`$RENEWED_LINEAGE` 作用域 deploy hook、正确处理 `acme.sh` 退出码 `2`（未到期）与 `--ecc`/`--home`、同时巡检源证书与运行副本 `$CRT_RUNTIME` 过期/漂移、显式 `--cert-name`、可原子回滚的 `migrate-tls2`、80 端口续期哨兵（`/run/nowhere-certbot-renewing`）、`tls=1` 重启后指纹刷新与 `adam probe --local` SNI 保留。
  - **保活、并发锁、自更新与各模块加固（`H8–H17`）**：Watchdog 一段重启限频（30 分钟上限 3 次）与 fail-closed 健康检查、BusyBox `flock` + 原子 `mkdir`+PID 回退锁、默认严格 SHA-256 自更新（`MAINT_SCRIPT_STRICT_SHA=1`）防降级与自动回滚、非 `source` 安全加载 `state_load` 且保留环境 `GITHUB_TOKEN`、非 systemd `/etc/cron.d/adam-maintain` 兜底、全局 `--lang zh|en` / `--yes` / `--non-interactive` / 非 root `--version`、`dangerous` 确认保护与重试上限（最多 3 次）、Xray `IPIfNonMatch` 防 SSRF、防火墙防 SSH 锁死、幽灵 Portal 识别修复，以及 Snell / Xray / Realm / Xray-Fwd / Caddy / CF Tunnel / 系统调优模块修复。
- **第二步：统一证书注册中心、服务生命周期、端口注册表与 `adam apply`**：
  - **统一证书注册中心（`adam certs [list|check|sync]`）**：单一 TCP-80 ACME 租约协调器（`cert_reg_acquire_port80` / `cert_reg_release_port80`）、原子校验同步（`cert_reg_sync_copy`）、`$RENEWED_LINEAGE` 作用域续期钩子与跨服务证书过期/漂移检查。
  - **统一服务生命周期与多发行版完整支持（`adam caps`）**：统一识别 `debian` / `rhel` / `alpine` 与 `systemd` / `openrc` / `none` 初始化后端，RHEL/Rocky 自动引导 `epel-release`，提供最小权限 systemd 沙箱模板与 OpenRC 脚本生成，以及带健康检查自动回滚的原子二进制升级。
  - **统一端口注册表（`adam ports [list|check|sync]`）**：汇总 SSH、Nowhere、Snell、Xray、Realm、Caddy 全部 TCP/UDP 端口作为单一真相源，支持冲突检测、UFW / `firewalld` 同步（含 SSH 防锁死保护）及 `net.ipv4.ip_local_reserved_ports` 持久化。
  - **声明式无头部署（`adam apply`）**：非 `source` 安全解析配置档或 `--env`，支持 `--dry-run`、`--lang`、`--yes`、`--non-interactive`，一键复现 Nowhere（`tls=1`/`tls=2`）、Snell、自动维护与防火墙同步。
- **第三步（v8.8）：Go 单二进制核心**：
  - 零外部依赖的 Go 1.24 标准库（`CGO_ENABLED=0`）静态裁剪 ELF 二进制（`adam-core-linux-amd64` / `adam-core-linux-arm64`，`8.8-core`），原生实现 C1/C2 归档校验与 `restore`、OpenSSL 兼容的 AES-256-CBC PBKDF2-HMAC-SHA256（60 万次迭代）归档加密（`backup --encrypt --in/--out`）、`crypto/x509` Nowhere 证书检查/同步、`caps`、`ports [list|check|sync]`、完整 `backup`、声明式 `apply`（支持 `KEY=VAL` 与 `KEY="VAL"` 配置档）及与 Bash 同构的 `doctor [--json]`；交互 `menu` / 裸 `adam`、快捷命令（`zt`/`pz`/`cxpz`/`cq`）、实机 `restore`、`migrate-tls2`、ACME 证书签发续期与全部协议向导透明委派给 `/usr/local/bin/adam-nowhere-manager.sh`（详见 [ADR-001](docs/adr-single-binary-core.md)）。
- **Nowhere `v3.5.0` 模块更新（`TARGET_NW_VERSION="v3.5.0"`）**：
  - 新增 Morph 档位 `grade`（默认 `full` / `core`）与掩码算法 `cipher`（默认 `chacha` / `aes`），贯通 Portal / Egress 安装向导、配置/草稿持久化、`nowhere_env_safe`、独立参数校验、Portal / Vector / Egress / Anywhere 分享链接 / Probe URL 生成、`nowhere fingerprint`（携带 `NOW_MORPH_TCP_PRELUDE`）及 `adam apply`（`APPLY_NOWHERE_MORPH_GRADE`、`APPLY_NOWHERE_MORPH_CIPHER`）。
  - 默认保持 `grade=full` + `cipher=chacha`（默认 URL 不附加冗余参数），现有 URL、密钥与证书保持不变，旧版 `v3.3.0` 配置可直接兼容加载。
  - 扩展 `print_upgrade_notes` 中英双语升级提醒：覆盖 `v3.4.0`（`cipher=aes` 两端一致无协商/回退、QUIC 流控窗口调整为单流 `4 MiB` / 连接接收 `16/16/32 MiB` / 发送 `8/16/32 MiB`、Linux GNU 无 AVX `SIGILL` 修复）与 `v3.5.0`（`grade=core` 两端均须 ≥ `v3.5.0` 且 `grade`/`cipher` 完全一致）。
- **继承 v8.7 体验与运维优化亮点**：
  - 首次进入交互主菜单或安装任意组件（Snell / Xray / Realm / Caddy / Cloudflare Tunnel / Nowhere）均自动安装 `/usr/local/bin/adam`，彻底消除非 Nowhere 场景下的 `adam: command not found`。
  - `adam probe [target] [--local]` 支持命令行传参与非交互默认目标，云厂商 NAT 无回流导致公网探测超时时自动回环 `127.0.0.1` 复测定位故障边界；`tls=1` 指纹读取改为优先按当前 PID 读 journalctl，零 `tls connection failed` 报错污染日志。
  - `adam doctor` 在 `ss -p` 隐藏进程名时按托管端口自动回退识别监听、精简 Xray/Nowhere 版本展示、修复受限内核下 `ufw` 空白输出，`--json` 区分 `unconfigured` 与 `not-installed`；`xray`/`snell` 健康检查对只读 `ip_local_reserved_ports` 自动降级为提示。
  - `xray_add_ss` 加密方式严格循环校验；ML-DSA-65 `pqv` 改为摘要展示且超长链接跳过不可扫二维码；主菜单中英文框线精准对齐并显示脚本版本号；Xray 转发统一 `[::]:PORT` 格式；Caddyfile 改用 Tab 缩进消除格式警告；手动 `adam watchdog` 输出健康反馈。
- **继承 v8.6 全部核心能力**：
  - CSPRNG 随机引擎、Xray REALITY 多 `shortIds` + ML-DSA-65 后量子签名 + RTT SNI 择优 + `adam xray edit` 热轮换、Snell v6 32–48 位变长 PSK、Nowhere `HANDSHAKE_TIMEOUT=auto`、全链路 `secure_curl` + SHA-256/512 + ELF 校验（兼容压缩 GitHub JSON 与 `mawk`）、8 项 systemd 沙箱加固、AES-256-CBC（PBKDF2 600k）加密备份恢复、两段式 Watchdog 自愈（30 分钟冷却）、`adam notify` 告警与 `adam export mihomo|singbox|surge` 多客户端导出。

---

## 主菜单

```
── 协议安装 ──
1) Nowhere     Portal / Egress：安装、配置、连接信息、证书、版本、一键修复
2) Snell v6    安装、多端口、跟随官方测试版自动更新、健康检查、一键修复
3) Xray        SS2022 / VLESS：REALITY Vision、XHTTP REALITY/TLS/CDN、VLESS Encryption、热编辑、端口转发
── 系统与转发 ──
4) 脚本更新    更新本脚本（SHA-256 校验）/ 重装快捷命令
5) 防火墙      ufw / firewalld：安装、放行与删除端口、同步托管端口、启停
6) Fail2ban    SSH 防爆破：封禁时长、被封 IP、启停
7) 系统调优    TCP 调优（tcpfit）/ 内存优化 / XanMod 内核 / DNS / IPv4·IPv6 优先级 / 禁用 IPv6 / SSH 密钥登录
8) 自动维护    两段式保活 / 自动更新 / 加密备份恢复 / 诊断 / 全局修复 / 告警推送 / 客户端导出
9) Realm       TCP/UDP/WS/WSS 端口转发、批量建规、TOML 校验、导入导出、一键修复
10) 域名反代   Caddy 多域名自动 HTTPS 反代与 Cloudflare Tunnel
11) 脚本卸载
```

---

## 命令行用法

```bash
adam                                       # 打开主菜单
adam --version                             # 查看 Adam 版本（无需 root）
adam [--lang zh|en] [--yes] help           # 查看全部子命令
```

| 分类 | 示例 |
| --- | --- |
| Nowhere | `adam nowhere` · `adam install` · `adam config` · `adam status` · `adam update` · `adam rollback` · `adam probe [--local]` · `adam migrate-tls2` · `adam nowhere-repair` |
| Snell | `adam snell` · `adam snell install` · `adam snell add-port` · `adam snell del-port 30002` · `adam snell health` · `adam snell repair` |
| Xray | `adam xray` · `adam xray add` · `adam xray edit [tag]` · `adam xray links` · `adam xray health` · `adam xray repair` · `adam xray fwd` |
| Realm 与反代 | `adam realm` · `adam proxy` · `adam caddy` · `adam tunnel` |
| 统一子系统 | `adam certs [list\|check\|sync\|renew\|issue]` · `adam ports [list\|check\|sync]`· `adam caps [--json]` · `adam apply <profile.env\|--env> [--dry-run]` |
| 防火墙与 Fail2ban | `adam fw allow 443/tcp,8000-8100` · `adam fw sync` · `adam f2b bantime 1h` · `adam f2b banned` |
| 系统调优 | `adam tune tcp` · `adam tune xanmod` · `adam tune dns set` · `adam tune prefer ipv4` · `adam tune ipv6 off` |
| 运维与维护 | `adam repair` · `adam doctor [--json]` · `adam notify` · `adam export mihomo\|singbox\|surge` · `adam backup [--encrypt]`· `adam restore <文件>` · `adam update-script` · `adam lang [zh\|en]` |

**Nowhere 快捷命令**：`zt`（状态）· `pz`（配置）· `cxpz`（重新配置）· `cq`（重启）

### Xray 节点安装与凭证迁移

迁移单个 VLESS 或 SS2022 客户端时，可选 Xray 菜单的导入项，也可给 `add`、`edit`、`import` 传 JSON 来源。已有节点不自动迁移。支持权限 0600 的文件、标准输入（`-`）、`env:变量名`、`node:标签`、Xray 入站配置及 Adam 备份。用 `--source-tag` 选择一个入站。不要把私钥或密码写入命令行。

```console
adam --non-interactive xray import --credentials /root/node.json --tag migrated
adam xray add --type vision --credentials - --tag west --port 9443
adam xray edit west --credentials node:old --port 8443
adam xray import --credentials backup:/root/adam-backup.tgz --source-tag old --tag restored
```

部分 JSON 可包含 `type`、`port`、`uuid`、`privateKey`（32 字节，无填充 base64url）、`shortIds`（偶数位十六进制字符串数组，每个最多 16 位）、`dest`（host:port）、`serverNames`（数组）或 SS2022 的 `method` 和 `password`（base64）。支持 `--uuid`、`--short-ids`、`--server-names`、`--dest`、`--port` 覆盖。公钥在本地推导，新建只生成缺失的密钥，编辑保留未指定凭证，沿用加锁、端口检查与防火墙同步。传输与证书参数另行指定。加密备份请先在安全环境中解密。

输入 REALITY 伪装 SNI 或目标时会检查 Cloudflare 别名、地址段、AS13335（通过 Team Cymru DNS）和 HTTPS 响应头。命中后可换域名或输入 0 取消。CLI 默认拒绝，需显式传入 `--allow-cloudflare` 才能覆盖。Cloudflare 目标可能被滥用为公共中转。DNS 变化、共享网络、查询受阻、响应头被隐藏都可能导致误判或漏判。

### 自动化与 Realm 中转

`adam status --json` 与 `adam doctor --json` 输出无凭证监控数据，结构版本为 `schema_version: 1`。诊断检查已配置 REALITY 目标的 TLS 1.3、HTTP/2、证书、重定向和握手耗时。仅手动运行 `adam doctor --nearby` 时额外检查目标域名的公网 DNS 解析地址（串行，最多 3 个，间隔 1 秒），不扫描网段。`adam realm doctor` 检查已启用的 TCP 后端并报告连接 RTT，不据此推断 UDP 可达性。

```console
adam --non-interactive realm add --listen 0.0.0.0:8443 --remote backend.example.org:443 --through 192.0.2.10 --send-proxy-version 2
adam export --format mihomo --raw --override-addr relay.example.org:8443
```

Realm 新安装及新选版本要求 **v2.9.6+**，包含 PROXY protocol 内存泄漏修复。已有版本锁定保留。新配置显式写入 `zero_copy = true` 和 `udp_timeout = 60` 秒，保留已保存的 UDP 超时值。Realm v2.9.6 在 Linux 普通 TCP 上自动使用 splice，WS/TLS/WSS 由核心单独处理，配置不会强制开启 splice。同端口、同协议的 IPv4 和 IPv6 监听并存时，IPv6 端点设置 `ipv6_only = true`。

`send_proxy` 仅用于已启用 PROXY protocol 接收的落地服务，例如已配置接收的 Xray/REALITY 入站。**Snell 必须关闭该选项**。创建、编辑或导入规则时，Adam 会拦截已确认的本机 Snell 目标。远端或无法识别的目标请自行核实。

`--through` 填本机源 IP。仅在后端支持时开启 PROXY v1/v2。导出覆盖主连接地址和端口，保留 SNI 与独立下载入口。**导出含凭证**，通过 SSH 收集的结果须妥善保管。原始格式分别为 Mihomo YAML 列表项、Surge 代理行、singbox JSON 数组，仅包含客户端支持的类型。

### 服务端出站路由

```console
adam xray outbound add --name home --domains example.org,geosite:youtube --file /root/upstream.json
adam xray outbound edit --name home --domains all --failure closed
adam xray outbound list
adam xray outbound doctor
adam xray outbound remove --name home
```

配置文件使用 0600 权限，或通过 `--file -` 读取。结构示例为 `{"protocol":"socks","address":"PUBLIC_IP","port":1080,"user":"USER","password":"PASSWORD"}`。使用独立上游的公网 IP，不能指向本机。支持 SOCKS5（`socks`）、HTTP（`http`）、自有 `vless` 节点（`uuid`、`sni`，REALITY 可加 `publicKey`、`shortId`），以及一个 `wireguard`/WARP 对端（`secretKey`、`publicKey`、`local` CIDR 数组，可选三字节 `reserved`）。明文上游仅用于可信网络。

私网和大陆拦截规则优先。按域名分流要求域名可见，未匹配流量默认直连，可用 `all` 兜底。已匹配流量默认故障断开。**`--failure direct` 在 Xray 健康探测判定故障时可能暴露本机 IP**。配置出站后会阻止客户端的 53/853 端口请求，域名交给上游解析，WireGuard 通过隧道使用 1.1.1.1。客户端本地 DNS 和 DoH 需另行管理。诊断通过各自独立的出站访问 api.ipify.org。删除规则后可能恢复直连。

### 内存优化

进入**系统调优 → 内存优化**，位于安装 XanMod 内核的正上方。512 MiB–1 GiB 主机建议先优化再装内核。先查看状态并预览方案，再确认执行。

```console
adam tune memory status --json
adam tune memory apply --preset recommended --dry-run
adam tune memory apply --yes
adam tune memory apply --preset custom --swap-mb 1024 --zram-pct 50 --zram-algo auto --swappiness 60 --yes
adam tune memory resize --swap-mb 512 --yes
adam tune memory remove --yes
```

推荐方案优先使用单个 zram（内存的 50%，限制在 256–2048 MiB，优先级 100，按 zstd → lz4 → lzo-rle → lzo 选择），再使用 `/swapfile.adam`（优先级 10）。可用物理内存总量不足 1800 MiB 时目标为 1 GiB，否则为 2 GiB。推荐方案扣除已有磁盘 swap，自定义可显式指定大小。磁盘交换文件最多使用可用空间的 25%，并至少预留磁盘总量的 15% 或 1 GiB，取较大值。按 64 MiB 向下对齐，不足 256 MiB 时仅用 zram。自定义文件为 256–2048 MiB，以 64 MiB 递增，至少保留 512 MiB 空间。原地缩容前需有 512 MiB 可用空间，需桥接时为 768 MiB。仅在已用交换量超过 zram 空闲容量时建立 256 MiB 临时交换文件。已用交换空间超过可用内存的 85% 时中止 swapoff。不修改分区和云商 `/swapfile`。只有显式指定 `--replace-existing` 才替换非托管的 `/swapfile.adam`，原文件保留供卸载时恢复。

可选 `--preset disk` 或 `--preset zram` 单独使用其中一种。用 `--swap-mb 0` 或 `--zram-pct 0` 关闭对应层。启用 zram 时 swappiness 默认 60，并暂时关闭 zswap，纯磁盘时默认 10。当 `/run/reboot-required.pkgs` 列出 linux-image 包，或 vmlinuz 软链指向同系列的更新内核时，暂缓启用 zram。同架构 XanMod 内核的修订号按数值比较。运行 XanMod 时，指向 generic 内核的软链不会阻止启用 zram。应用前自动检查运行内核的 zram 设备或可加载模块。设备被占用、模块不可用或加载失败时，推荐方案降级为纯磁盘并提示原因，显式要求 zram 时则报错。内存优化菜单和 `adam tune memory status` 均显示内核类型、zram 可用性和原因。加上 `--json` 可只读获取内核类型 `kernel_type`（xanmod、generic、other 或 unknown）、可用性 `zram_available` 及原因 `zram_reason`，不会加载模块。修改需要 root 和 CAP_SYS_ADMIN，容器内即使有此权限也禁止修改。非 systemd 环境跳过 zram、THP 持久化和 OOM 保活。可选 `--with-earlyoom` 默认关闭，需已有 /usr/bin/earlyoom，不自动安装软件包。

独立配置 sysctl 和 THP，使用 systemd OOM 调整保护 SSH 和受管服务，无需重启这些服务。请妥善保管 `/var/lib/adam/memory-state.json` 以便恢复。卸载 Adam 时先停业务服务，再清理内存优化，包括对托管文件的本地修改。状态损坏或无法安全停用交换空间时，禁用 Adam 的内存服务并提示手动清理。若 `/etc/sysctl.d/99-z-adam-memory.conf` 等托管文件已被修改，先核对内容，确认丢弃修改时可执行 `adam tune memory remove --force`。doctor 和 fleet 报告交换空间压力、优先级、换核就绪状态、服务状态、实时 OOM 评分和配置偏差。fleet 只报告建议型内存告警，不因此阻断升级。`/swapfile.adam` 和 `/var/lib/adam/memory-backups` 应由 root 持有，权限分别为 0600 和 0700。四个子命令均支持无凭证 `--json`（schema 1）。

### 调优中的 SSH 密钥登录

**保留当前会话和救援控制台**，先在云安全组开放新 TCP 端口。运行 `adam tune ssh` 查看实际监听、socket/服务状态、生效认证、密钥指纹和防火墙（仅查看用 `--status`）。选择 1 只改端口，2 复用 root 公钥只禁密码，3 两者一起，4 查看或导入公钥，5 回滚备份。新端口限 22 或 1024–65535。CLI 只有指定 `--disable-password` 才禁密码。单独导入密钥立即生效。

可粘贴 OpenSSH 公钥或用 `--key-file PATH`、`--key-file -`。支持 Ed25519、ECDSA P-256/384/521、安全密钥 Ed25519/ECDSA 和至少 2048 位 RSA。低于 3072 位的 RSA 须另行确认或指定 `--allow-weak-key`。已有受限密钥不能去掉限制重复导入。

```console
adam --non-interactive --yes tune ssh --stage prepare --port 2222 --disable-password --key-file /root/admin.pub
ssh -o PreferredAuthentications=publickey -p 2222 root@SERVER_IP
adam tune ssh --stage commit --backup-dir /var/lib/adam/backups/ssh-TIMESTAMP-ID
adam tune ssh --rollback --backup-dir /var/lib/adam/backups/ssh-TIMESTAMP-ID
```

准备阶段保留原端口和认证，校验 sshd、放行新端口，改端口时将 socket 激活迁移到 SSH 服务。在另一终端实际验证密钥登录成功后，才可输入 `CONFIRM` 或使用打印出的备份目录执行 commit。**即使指定 --yes 也不会自动提交**。独立 systemd 定时器或 OpenRC 看门狗约 180 秒后自动回滚，也可手动执行 rollback。备份目录 `/var/lib/adam/backups/ssh-*/` 的清单记录文件摘要、权限、服务状态和网络变更。

提交时校验最终策略和监听。准备阶段可选 `--close-old-firewall-ports`，验证通过后才删除 UFW/firewalld 的旧 TCP 端口显式放行规则。请先检查 nftables/iptables 拒绝策略。SELinux 改端口需要 semanage。Adam 检查 Include 与 Match，适用时前置托管 drop-in，冲突时拒绝继续。本机 banner 无法证明云网络放行或私钥匹配。

### REALITY 可选服务器认证

新建使用 REALITY 的 Vision、XHTTP 节点（含上下行分离）时，ML-DSA-65 后量子认证**默认关闭**。可在 `adam xray add` 后加 `--mldsa on` 或在向导中开启。已有节点保持原设置。使用 `adam xray edit TAG --mldsa on` 或 `--mldsa off`（编辑菜单第 6 项）切换后，请重新导入链接。关闭会移除服务端种子和验签公钥。开启会使链接明显变长，部分伪装站点可能握手失败。此开关不影响 X25519MLKEM768。

### REALITY Vision 的 VLESS 回落

默认关闭。仅在 REALITY 握手认证成功后，Xray 才能将不匹配的 VLESS 首包转发给可信的明文 TCP 服务。普通浏览器和未通过 REALITY 认证的连接仍转到原 [REALITY target](https://xtls.github.io/config/transports/reality.html)。此选项不改变该目标、XHTTP 路由、分享链接或客户端导出。

```console
adam xray add --type vision --tag web --port 443 --sni example.org --fallback 127.0.0.1:8080
adam xray edit web --fallback '[::1]:8081' --fallback-xver 1
adam xray edit web --fallback off
```

可在 Vision 新建向导或编辑菜单第 **7** 项配置。指定目标会替换回落列表，编辑时省略该参数则保留原配置。仅在接收端支持 PROXY protocol 时随目标指定 `--fallback-xver`（默认 0 关闭，1 文本，2 二进制）。Caddy 快捷选项使用已启用的 HTTP 站点，连接本机回环地址，xver 为 0，原请求 Host 须匹配站点域名。Adam 不为目标开放防火墙端口，也不托管后端，请单独检查后端是否可用。

### XHTTP 上下行分离

运行 `adam xray add`，选择 **3 → XHTTP CDN**。默认上传、下载均经过 CDN。在分离选项中选 **2**，上传直连源站，下载通过 CDN 的 HTTPS 入口。分享链接会暴露源站地址。客户端须支持 Xray `downloadSettings` 或 Mihomo `xhttp-opts.download-settings`，旧客户端可能忽略下载线路。

```text
adam xray add --type xhttp-cdn --domain cdn.example.com --client-port 443 --upload-host 192.0.2.9 --port 2053 --cert /etc/letsencrypt/live/cdn.example.com/fullchain.pem --key /etc/letsencrypt/live/cdn.example.com/privkey.pem
```

源站 IP 或未开启代理的域名须允许客户端直连 2053 端口。将 CDN 的 443 端口回源到同一个 Xray 监听端口，保留路径并关闭缓存和缓冲。两条线路都以 CDN 域名作为 SNI，请提供覆盖该域名且客户端信任的证书。关闭分离后仍可选择自动自签或明文回源。若域名已接入 CDN 且源站证书匹配，`xhttp-tls` 也可使用相同的命令行参数。

新建 CDN/TLS 节点默认单次 POST 上限为 1,000,000 字节，发包最小间隔 20 毫秒，服务端 stream-up 间隔 30 秒。创建时可追加 `--xhttp-tuning '{"scMaxEachPostBytes":524288,"xmux":{"maxConnections":0,"maxConcurrency":12}}'` 覆盖默认值。连接数和并发数限制只能有一个大于零。XMUX 默认使用 3 条连接，不限制连接复用次数，最多 800 次请求，复用时长 2,400 秒，保活间隔 30 秒。修改端口或轮换路径后请重新导入链接。

#### 双入口分离

在 XHTTP CDN 向导中选择 **3–6**，依次对应下表四种组合。默认行为保持不变。

| 路线 | 上传 | 下载 | 分享链接公开的信息 |
| --- | --- | --- | --- |
| `cdn-cdn` | CDN | CDN | 两个 HTTPS 入口 |
| `cdn-reality` | CDN | REALITY | 下载直连地址 |
| `reality-cdn` | REALITY | CDN | 上传直连地址 |
| `reality-reality` | REALITY | REALITY | 两个直连地址 |

```text
adam xray add --tag pair --type xhttp-cdn --route cdn-reality --domain edge.example.com --port 2053 --client-port 443 --download-host 192.0.2.9 --download-listen 8443 --sni target.example.com
adam xray relay pair
```

请替换示例地址，REALITY 伪装站点须在 443 端口支持 TLS 1.3 和 HTTP/2。第一条命令在同一主机创建两个 RAW 入口，分别终止 TLS 或 REALITY，再通过 Linux 抽象 Unix 套接字转到**同一个 XHTTP 入站**。两条线路都使用 HTTP/2。请保留相同路径，关闭 CDN 缓存和缓冲，各自回源到相应监听端口。另一台 VPS 可以透传 TCP 到主机。第二条命令仅打印 HAProxy 示例，不会修改远端。

`--port` 和 `--download-listen` 是不同的本机端口。公网入口使用 `--upload-host`、`--client-port`、`--download-host` 和 `--download-port` 设置。REALITY 默认跟随监听端口，CDN 默认使用 443。下载域名可以通过 `--download-sni` 单独指定。CDN 边缘节点需要可信证书，回源 SNI 应与 `--domain` 匹配。严格验证回源证书时请指定 `--cert` 和 `--key`。双 REALITY 不需要证书，两个入口共用密钥和 short IDs。

请使用支持 XHTTP 分离下载的 Xray 或 Mihomo。已实测 Xray 26.11.9 和 Mihomo 1.19.35。导出 sing-box 和 Surge 时会提示并跳过双入口节点。开启额外 VLESS 加密或 ML-DSA 验证时，Mihomo 导出也会提示并跳过该节点。

---

## 仓库目录结构与开发协作

Go 管理器位于 `core/`，负责菜单、服务配置、维护、证书、备份与实机 `adam apply`。初始化系统、包管理器、Certbot 和 acme.sh 作为外部工具运行。使用 acme.sh 的 DNS 插件前需安装 acme.sh。TCPFit 为可选功能，调用上游发布的程序。Go 生成供 `openrc-run` 读取的服务声明，以及直接调用 Adam 的 crontab 条目。

- `core/cmd/adam/` 包含命令行入口与菜单。
- `core/internal/` 包含协议管理与共享系统模块。
- `core/internal/i18n/en.tsv` 是 Go 内嵌的中英双语词典。
- `core/contract/` 通过 Docker 在 Debian 12、Rocky 9 与 Alpine 3.22 上运行十组黑盒测试。
- `core/cmd/repotool/` 负责构建、格式检查和准备发行文件，包括 v8.9 更新桥接文件。

```sh
go -C core run ./cmd/repotool lint
go -C core vet ./...
go -C core test -race ./...
go -C core run ./cmd/repotool build /tmp/adam-build
ADAM_CONTRACT_IMAGES="debian:12-slim rockylinux:9 alpine:3.22" go -C core test -count=1 -v -timeout=20m ./contract -run '^TestContracts$'
```

---

## 文件位置

| 路径 | 内容 |
| --- | --- |
| `/usr/local/bin/{adam,zt,pz,cxpz,cq}` | 指向 `adam-core` 的入口 |
| `/usr/local/bin/adam-core` | 原生安装器安装的静态 Go 管理器 |
| `/etc/nowhere/` | Nowhere 配置、密钥、证书 |
| `/etc/snell/` | Snell 主配置；附加端口配置在 `ports/` 下 |
| `/opt/adam-xray/`、`/etc/adam-xray/` | 独立 Xray 二进制、节点配置、转发规则与证书 |
| `/etc/adam-realm/` | Realm 合并配置与规则元数据 |
| `/etc/adam-caddy/`、`/etc/adam-cloudflared/` | Caddy 反代站点与 Cloudflare Tunnel 配置 |
| `/etc/adam/` | 自动维护设置、语言偏好、告警推送配置（`notify.env`，`0600`）与调优原始配置备份 |
| `/var/log/adam-maintain.log` | 保活自愈与自动更新事件日志（`0600`） |

---

## 注意事项

- **Nowhere v3.6.1 兼容性**：Portal、Vector、Egress、分享链接及 `nowhere fingerprint` 两端必须配置完全相同的 `morph`、`grade`（默认 `core` / `full`）与 `cipher`（默认 `aes` / `chacha`），没有协商也没有回退。上游 `v3.6.0` 引入 UDP Socket Extension（UDP 线协议与 `v3.5.x` 及更早版本不互通）并将 Morph 默认值从 `full` + `chacha` 切换为 `core` + `aes`；`v3.6.1` 新增直连 UDP 每流 LRU 缓存且与 `v3.6.0` 完全互通。跨越 `v3.6.0` 升级时请同步升级所有节点与客户端。
- **REALITY 客户端兼容性**：较新的 Xray 版本要求客户端握手带 `X25519MLKEM768`（并支持可选 ML-DSA-65 `pqv` 验签），旧客户端可能超时。请使用较新的 Xray 内核客户端，或在安装 Xray 时固定旧版本。
- **NTP 时钟同步**：REALITY 已启用 `"maxTimeDiff": 60000`（容忍 ±60 秒偏差），可使用 `adam doctor` 检查时钟同步。
- **云厂商安全组**：脚本只管理本机防火墙（`ufw` / `firewalld`），云厂商控制台的安全组需要自行放行端口。

---

## 致谢

本项目基于或参考了以下开源项目：

- [NodePassProject/Nowhere](https://github.com/NodePassProject/Nowhere) — Nowhere 协议
- [NodePassProject/Anywhere](https://github.com/NodePassProject/Anywhere) — Nowhere 客户端
- [chikacya/nowhere-sh](https://github.com/chikacya/nowhere-sh) — Nowhere 部署脚本
- [Surge Snell](https://kb.nssurge.com/surge-knowledge-base/release-notes/snell) — Snell 协议
- [XTLS/Xray-core](https://github.com/XTLS/Xray-core) — Xray 内核
- [zhboner/realm](https://github.com/zhboner/realm) — Realm 端口转发
- [caddyserver/caddy](https://github.com/caddyserver/caddy) & [cloudflare/cloudflared](https://github.com/cloudflare/cloudflared) — 域名反代与内网穿透
- [MHSanaei/3x-ui](https://github.com/MHSanaei/3x-ui) — 防火墙、Fail2ban 与 VLESS 入站的设计参考
- [Eric86777/vps-tcp-tune](https://github.com/Eric86777/vps-tcp-tune) — Snell 保活与系统调优的设计参考
- [Kylin010/tcpfit](https://github.com/Kylin010/tcpfit) — TCP 调优

## 许可证

[AGPL-3.0](LICENSE)

## 免责声明

本脚本仅供学习与合法用途，请遵守所在地区的法律法规。使用本脚本造成的任何后果由使用者自行承担。

## Hy2+FEC 节点（v9.8 新增）

主菜单第 14 项或 `adam hy2`：一键安装 Hysteria2 节点，可选打开 FEC 前向纠错（高丢包线路自动修复丢包，低延迟自动关闭）。装完输出标准 `hysteria2://` 链接（Surge/Egern 直连）与 FEC 导入链接（Windows/macOS 专用客户端真 FEC）；`adam export hy2` 随时重新导出。支持改端口/域名/带宽/密码、备份、升级、卸载，与 Vision/Snell/SS2022 共存不抢端口域名。


---

# Adam VPS Manager (v9.9)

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

## What's New in v9.9

Installation and self-update now use public `vX.Y` releases and `adam-linux-<arch>` binaries.

## What's New in v9.8

- **Surge export gains VLESS**: Surge client export now includes vision, xhttp-reality, xhttp-tls and xhttp-cdn nodes (previously Snell/SS2022 only), mapping encryption, reality-mldsa65-verify and client-fingerprint (randomized/edge/ios normalized to chrome); nodes with invalid values are skipped whole instead of emitting partial lines.

## What's New in v9.6

- **Snell DNS stub fallback**: fresh installs whose first valid nameserver is a loopback stub (e.g. `127.0.0.53`) default Snell upstream DNS to `8.8.8.8, 1.1.1.1`; new ports inherit primary DNS, manual DNS is preserved across install/update/repair, and invalid upstreams (loopback/unspecified/multicast) are rejected.

## What's New in v9.5

**Outbound alerts.** Maintenance → 23 imports a local `0600` file into `/etc/adam/notify.json`. Example with a placeholder endpoint
```json
{"node_id":"edge","cooldown_hours":12,"channels":[{"kind":"webhook","url":"https://example.org/alerts"}]}
```
Use a node alias. Telegram needs `token` and `chat`, Bark needs an HTTPS push URL, and ntfy/webhook accept an HTTPS URL and optional bearer token. Keep credentials local. No listener is opened. Restart loops, certificate failures or expiry within 14 days, backup failures and audits use the same dispatcher. The cooldown is 6–24 hours (default 12). Recovery includes the suppressed count. Tests bypass cooldown. Protect `/var/lib/adam/notify-state.json` (0600).

```text
adam notify status --json
adam notify test --json
adam integrity init --json
adam integrity verify --notify --json
adam doctor --smoke --json
adam fleet audit --baseline /etc/adam/fleet-baseline.json --nodes edge,exit --notify --json
adam fleet upgrade --core realm --version v2.9.7 --canary --canary-node edge --dry-run --json
adam export render --all --out ./profiles-new --json
adam fleet relink --node exit --new-ip 203.0.113.10 --json
```

**Integrity and rollout.** Initialize only on a trusted machine. Maintenance → 24 captures SHA-256 digests and unit, cron and container allowlists in `/var/lib/adam/integrity.json`. Reinitializing accepts the current state. Verification is read-only. On each Snell target put the trusted extracted binary SHA-256 in `/etc/adam/snell.sha256` (0600). Daily maintenance checks an existing baseline and fleet inventory. An optional fleet baseline (0600) looks like `{"versions":{"realm":"v2.9.7"},"zram":true,"realm_udp_timeout":60}`. Preview first. Replace `--dry-run` with `--yes` to deploy, adding `--canary-only` to stop after the pilot. Each host must pass integrity, version and listener checks. Failure stops rollout. Exit codes are 1 runtime/SSH, 2 input/permissions, 10 drift, 11 integrity, 12 rollback verified and 13 rollback failed. For 13 check `alert_failed` and intervene immediately.

**Offline profiles and migration.** Choose a new directory. Use `--client surge|egern|mihomo|singbox` instead of `--all` for one file. A trusted local `--template` wraps `{{.Body}}` and may use `{{.Client}}` and `{{.Count}}`. Use `--override-addr host:port` locally or `--fragments DIR --inventory FILE` with private (0600) `DIR/<alias>/{surge,mihomo,singbox}.raw` from `adam export --format FORMAT --raw`. Egern uses Surge data. Only paths, counts and digests appear in JSON. The files contain credentials.

Inventory `Via` describes client chains. Declare physical Realm edges separately in `<inventory>.relays.json` (0600), for example `[{"from":"edge","to":"exit","rule":"001","target_host":"exit.example.org","target_port":443,"protocol":"xray","send_proxy":false}]`. Use the actual rule ID and current target. Never enable PROXY for Snell. Review the preview before adding `--apply --yes --re-export`. On restore with `--node` and `--new-ip`, confirm the relink or explicitly add `--relink` for automation. Verify SSH host keys first.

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

## What's New in v9.3

- **Snell v6 hardening**: latest-version discovery now re-probes from the release-notes result, covers `rc1` and cross-patch prereleases, accepts hyphenated tags, and distinguishes network failures from 404s, so the newest test/stable build is found reliably. ARMv7 now gets an explicit error (official v6 dropped `linux-armv7l`). Health checks compare versions via `version.txt` with a longer timeout.
- **Snell update safety**: new `SNELL_AUTO_UPDATE_POLICY` (`all` / `stable-only` / `notify-only`), beta-channel auto-update defaults off in the wizard, and newer-major / prerelease upgrades surface as alerts instead of applying silently. `unsafe-raw` now defaults to a loopback listen address; public binds require explicit opt-in.
- **Snell configuration**: custom DNS upstream (`dns`) and `egress-interface` (with systemd/OpenRC capability injection), `--listen-host`, legacy `obfs`/`ipv6` keys stripped on write, Surge export emits `mode=` only for v6+, reuse/TFO controls, extra ports editable in place, per-port logs with `SNELL_LOG_LEVEL`, deeper health checks, and an append-only download SHA-256 audit log.
  - On fresh installs, if the first valid nameserver in `/etc/resolv.conf` is a loopback stub (e.g. `127.0.0.53`), Snell defaults to `8.8.8.8, 1.1.1.1`. Otherwise it uses the system resolver. Override with `--dns-servers 9.9.9.9,1.1.1.1` or select system DNS with `-` or `none`. New ports inherit the primary DNS unless overridden. Existing settings and the system resolver file are preserved.
- **Nowhere upstream alignment**: upstream is still `v3.6.1`; share links now always carry explicit `net=tcp` (UDP already carried `net=udp`), matching the upstream share-URL clarification.

## What's New in v9.1

- **Nowhere `v3.6.1` Support & Protocol Alignment (`TARGET_NW_VERSION="v3.6.1"`)**:
  - Updated default Morph profile to `grade=core` + `cipher=aes` across Portal/Egress wizards, Egress URL parsing, and `adam apply`, matching upstream `v3.6.0+` defaults.
  - Service URLs (`portal://`, `vector://`, `egress://`, `nowhere fingerprint`), `nowhere://` share links, `anywhere://` deep links, and QR codes now always emit explicit `morph=1&grade=<grade>&cipher=<cipher>` (or `morph=0`) parameters so `v3.5.x`/`v3.6.x` peers and clients never silently diverge.
  - Added breaking-upgrade protection across the `v3.6.0` boundary (UDP Socket Extension wire format break and Morph default flip): automatic maintenance blocks silent upgrades from `< v3.6.0` to `>= v3.6.0`, interactive `update` / `select-version` prompt for peer confirmation, non-interactive upgrades require `--peers-upgraded`, and bilingual upgrade notes cover `v3.6.0` and `v3.6.1` (Direct UDP per-Flow LRU cache).
- **Nowhere Reliability & UX Fixes**:
  - Fixed empty Morph Prelude display in `config.txt` and `adam config` (`MORPH_TCP_PRELUDE_VALUE` / `MORPH_UDP_PRELUDE_VALUE`), init-aware common command hints (`systemd` / OpenRC / container), and `adam logs` messaging without systemd/OpenRC.
  - Fixed `backup` / `restore` archive validation to preserve `acme.sh` (`letsencrypt-dns`) certificates under `/etc/nowhere/certs/<domain>/*.pem`, and added an upfront `acme.sh` installation check with clear guidance in wizard and ACME flows.
  - Fixed `adam nowhere-repair` on Egress to preserve `EGRESS_HANDSHAKE_TIMEOUT` as `NOW_HANDSHAKE_TIMEOUT`, and made `tls=1` share-link rendering degrade gracefully when the runtime TLS pin is temporarily missing (still printing available links with a warning).
  - Fixed Egress URL parser and paste sanitizer to follow upstream "first recognized duplicate wins" semantics, fixed `adam doctor` false positives for `0640` `/etc/nowhere/.service.env` under OpenRC, added targeted root fallback for unprivileged bind failures, ensured daily maintenance always refreshes `tls=1` pin even without a notifier, and aligned `adam apply` (certificate reuse check, prelude/timeout/listen-host fields, and staging layout).

## What's New in v9.0

- The native Go manager now runs the bilingual menus, protocol installers, service maintenance, and `adam apply`.
- The release ships static `adam-core` and bootstrap binaries for Linux amd64, arm64, 386, and ARMv7. Each download has a SHA-256 checksum, and the release includes a `SHA256SUMS` manifest.
- v8.9 hosts can upgrade in place through the transition script. Go installations can use `adam update-script` for future updates and retain the previous binary for rollback.

## What's New in v8.9

The following describes the published v8.9 release.

- Nowhere's Portal wizard shows prompts while holding its maintenance lock and hides authenticated Vector SOCKS input. TLS=1 and TLS=2 connection reports include concrete Anywhere share and import links, plus enabled Vector and Egress links when their trust settings are available.
- Portal apply on systemd uses the same deployment path from Bash and adam-core. It validates the public address and TLS certificate, retains the existing shared key unless explicitly replaced, and reports activation failures. Install the Nowhere binary before applying. Use `adam install-egress` for a local Egress service.
- Binary installs and updates require an upstream SHA-256 digest. Nowhere stages service changes, switches certificate generations as a pair, and restores the previous deployment when activation fails.

## What's New in v8.8

Release v8.8 is merged directly into `main` (`SCRIPT_VERSION="8.8"`, `CoreVersion="8.8-core"`, `TARGET_NW_VERSION="v3.5.0"`) and brings **three core upgrade steps** plus the **Nowhere v3.5.0 module update**:

- **Step 1 — Security, TLS & Keepalive Hardening (`C1–C2`, `H1–H17`)**:
  - **Restore-Time Security (`C1`, `C2`)**: Pre-extract static & content validation (`_restore_validate_archive` via Python `tarfile` + strict Bash fallback) and `nowhere_env_safe` reject `.env` shell injection, unsafe Fail2ban directives (`action*`, `filter`, `logpath`), `renewal-hooks/*`, `cert-sync.sh`, `renewal/*.conf` hooks, and SUID/SGID/sticky bits; extraction enforces `--no-same-owner --no-same-permissions`; symlinks are restricted to canonical Let's Encrypt `live/*.pem -> ../../archive/*/*.pem` targets only (eliminating `//`, `/./`, `..`, and ` -> ` bypasses).
  - **TLS & ACME Reliability (`H1–H7`)**: Dual-stack IPv4/IPv6 DNS validation (removes IPv4-only `--http-01-address 0.0.0.0`), atomic verified cert sync (no `0600` downgrade fallback), `$RENEWED_LINEAGE`-scoped deploy hooks, `acme.sh` exit code `2` (not due) + `--ecc` + `--home` handling, source + runtime (`$CRT_RUNTIME`) expiry/drift checks, explicit `--cert-name`, hardened `migrate-tls2` with atomic rollback, port-80 renewal sentinel (`/run/nowhere-certbot-renewing`), `tls=1` pin refresh on restart, and `adam probe --local` SNI preservation.
  - **Keepalive, Locking, Self-Update & Module Hardening (`H8–H17`)**: Watchdog Stage-1 restart cap (3/30 min) & fail-closed `nowhere_healthy`, BusyBox `flock` + atomic `mkdir`+PID fallback locking, strict SHA-256 self-update (`MAINT_SCRIPT_STRICT_SHA=1`) with downgrade refusal & rollback, non-`source` `state_load` + env `GITHUB_TOKEN` preservation, non-systemd `/etc/cron.d/adam-maintain` fallback, global `--lang zh|en` / `--yes` / `--non-interactive` / non-root `--version`, `dangerous` confirmation guard & max-3 retry cap, Xray `IPIfNonMatch` SSRF defense, SSH lockout abort guard, ghost-Portal detection fix, and Snell / Xray / Realm / Xray-Fwd / Caddy / CF Tunnel / Tuning fixes.
- **Step 2 — Unified Certificate Registry, Service Lifecycle, Port Registry & `adam apply`**:
  - **Unified Cert Registry (`adam certs [list|check|sync]`)**: Single TCP-80 ACME lease coordinator (`cert_reg_acquire_port80` / `cert_reg_release_port80`), atomic verified cert sync (`cert_reg_sync_copy`), `$RENEWED_LINEAGE`-scoped deploy hooks, and cross-service expiry/drift monitoring.
  - **Unified Service Lifecycle & Multi-Distro Completeness (`adam caps`)**: Unified `debian` / `rhel` / `alpine` detection, `systemd` / `openrc` / `none` init abstraction, automatic RHEL/Rocky `epel-release` bootstrap, minimal systemd sandbox profiles + OpenRC script generator, and atomic binary upgrades with automatic rollback.
  - **Unified Port Registry (`adam ports [list|check|sync]`)**: Single TCP/UDP port truth table across SSH, Nowhere, Snell, Xray, Realm, and Caddy with conflict checks, UFW & `firewalld` synchronization (with SSH lockout guard), and `net.ipv4.ip_local_reserved_ports` persistence.
  - **Declarative / Headless `adam apply`**: Non-`source` answer-file / `--env` deployment engine supporting `--dry-run`, `--lang`, `--yes`, and `--non-interactive` across Nowhere (`tls=1` & `tls=2`), Snell, maintenance timers, and firewall sync.
- **Step 3 — Go Single-Binary Core (`adam-core`, `adam-bootstrap.sh`)**:
  - Zero-dependency Go 1.24 stdlib (`CGO_ENABLED=0`) static stripped ELF binaries for `linux/amd64` and `linux/arm64` (`adam-core 8.8-core`) implementing native C1/C2 tar validation, OpenSSL-interoperable AES-256-CBC PBKDF2-HMAC-SHA256 (600,000-iter) archive encryption (`backup --encrypt --in/--out`) & `restore`, native `crypto/x509` Nowhere cert inspection/sync, `caps`, `ports [list|check]`, declarative `apply` (accepting `KEY=VAL` and `KEY="VAL"` profiles), `doctor [--json]`, and transparent delegation to `/usr/local/bin/adam-nowhere-manager.sh` for interactive `menu` / bare `adam`, shortcuts (`zt`/`pz`/`cxpz`/`cq`), `ports sync`, full `backup`, `migrate-tls2`, ACME cert flows, and protocol wizards (see [ADR-001](docs/adr-single-binary-core.md)).
- **Nowhere `v3.5.0` Module Update (`TARGET_NW_VERSION="v3.5.0"`)**:
  - Added Morph `grade` (`full` default / `core`) and `cipher` (`chacha` default / `aes`) across Portal & Egress wizards, saved config/draft files, `nowhere_env_safe`, independent sanitization, Portal / Vector / Egress / Anywhere share-link / Probe URL builders, `nowhere fingerprint` calls (with `NOW_MORPH_TCP_PRELUDE`), and declarative `adam apply` (`APPLY_NOWHERE_MORPH_GRADE`, `APPLY_NOWHERE_MORPH_CIPHER`).
  - Defaults remain `grade=full` + `cipher=chacha` (omitted from default URLs), keeping existing URLs, keys, and certificates unchanged and ensuring legacy `v3.3.0` configs load cleanly.
  - Extended `print_upgrade_notes` with bilingual `v3.4.0` (`cipher=aes`, no negotiation/fallback, QUIC flow-control windows `4 MiB` stream / `16/16/32 MiB` conn / `8/16/32 MiB` send, Linux GNU non-AVX `SIGILL` fix) and `v3.5.0` (`grade=core`, matching `grade` & `cipher` on both peers) reminders.
- **Included from v8.7**:
  - Automatic `/usr/local/bin/adam` shortcut bootstrap on first interactive menu launch and across every component installer (Snell, Xray, Realm, Caddy, Cloudflare Tunnel, Nowhere).
  - Enhanced `adam probe [target] [--local]` with CLI arguments, non-TTY defaults, and automatic loopback (`127.0.0.1`) diagnosis when cloud NAT lacks hairpinning; journal-first TLS fingerprint lookup eliminating spurious `tls connection failed` log noise.
  - Container / `hidepid` resilient diagnostics: `adam doctor` falls back to managed-port matching when `ss -p` hides process names, formats concise versions, reports restricted `ufw` clearly, and distinguishes `unconfigured` vs `not-installed` in `--json`; `xray`/`snell` health checks downgrade read-only `ip_local_reserved_ports` cleanly.
  - Strict cipher validation in `xray_add_ss`, compact ML-DSA-65 `pqv` summary & QR length guard (`>1200` chars), tab-formatted Caddyfile (0 Caddy format warnings), bracketed `[::]:PORT` Xray forward display, aligned bilingual menu banner with script version, and interactive `adam watchdog` summary.
- **Included from v8.6**:
  - **CSPRNG Engine**: Cryptographic randomness across keys, ports, shortIds, paths, and Snell 32–48 char PSKs.
  - **Protocol Anti-Fingerprinting & Post-Quantum**: Xray REALITY multi-shortIds, CSPRNG `spiderX`, `maxTimeDiff: 60000`, ML-DSA-65 (`&pqv=`), RTT latency-ranked SNI selection, XHTTP `xPaddingBytes`, ECDSA P-256 self-signed certs, and `adam xray edit` hot-rotation; Nowhere `HANDSHAKE_TIMEOUT=auto`.
  - **Supply-Chain & Runtime Security**: `secure_curl` (HTTPS TLS ≥ 1.2), official SHA-256/SHA-512 + native ELF verification (minified GitHub JSON & `mawk` compatible), systemd 8-directive sandbox hardening, `.sha256`-verified self-update, and AES-256-CBC (PBKDF2 600k) encrypted backups.
  - **Observability & Self-Healing**: Two-stage Watchdog self-healing (30-min cooldown), `adam notify` (Telegram/Bark/Webhook), NTP sync check, `adam doctor --json`, and `adam export mihomo|singbox|surge`.

---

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

## Hy2+FEC Node (new in v9.8)

Menu item 14 or `adam hy2`: one-click Hysteria2 node with optional FEC forward error correction (repairs loss on high-loss links, auto-off on low latency). Outputs a standard `hysteria2://` link (Surge/Egern) and an FEC import link (Windows/macOS client); re-export anytime with `adam export hy2`. Change port/domain/bandwidth/password, backup, upgrade, uninstall; coexists with Vision/Snell/SS2022 without port/domain conflicts.


---

闭源分发：本仓库只提供编译好的程序，源码不公开。禁止逆向工程与再分发。
Closed-source distribution: compiled binaries only, source is not public. Reverse engineering and redistribution are prohibited.
