#!/usr/bin/env bash
set -euo pipefail
arch=$(uname -m); case $arch in x86_64) a=amd64;; aarch64) a=arm64;; i386|i686) a=386;; armv7*) a=arm;; *) echo "不支持的架构 $arch"; exit 1;; esac
base="https://github.com/siyep/adam/releases/latest/download"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
curl -fsSL "$base/adam-linux-$a" -o "$tmp/adam-core"
curl -fsSL "$base/SHA256SUMS" -o "$tmp/SHA256SUMS"
(cd "$tmp" && grep " adam-linux-$a\$" SHA256SUMS | sed "s/adam-linux-$a/adam-core/" | sha256sum -c -)
install -m 0755 "$tmp/adam-core" /usr/local/bin/adam-core
ln -sf adam-core /usr/local/bin/adam
echo "安装完成，运行 adam menu"
