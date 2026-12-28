#!/usr/bin/env bash
set -euo pipefail
arch=$(uname -m); case $arch in x86_64) a=amd64;; aarch64) a=arm64;; i386|i686) a=386;; armv7*) a=arm;; *) echo "不支持的架构 $arch"; exit 1;; esac
url="https://github.com/siyep/adam/releases/latest/download/adam-linux-$a"
curl -fsSL "$url" -o /usr/local/bin/adam && chmod +x /usr/local/bin/adam
echo "安装完成，运行 adam menu"
