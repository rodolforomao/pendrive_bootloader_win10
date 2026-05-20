#!/usr/bin/env bash
# Instala só o comando woeusb (sem GUI). Corrige erro de compilação do wxPython no pipx.
set -euo pipefail
[[ "${EUID:-$(id -u)}" -eq 0 ]] || { echo "Execute: sudo $0"; exit 1; }

apt-get update -qq
apt-get install -y git p7zip-full python3-pip \
  grub-efi-amd64-bin grub-pc-bin parted dosfstools ntfs-3g wimtools

pip_flags=()
python3 -m pip --version >/dev/null 2>&1 && pip_flags=(--break-system-packages)

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
git clone --depth 1 https://github.com/WoeUSB/WoeUSB-ng.git "$tmp/WoeUSB-ng"
cd "$tmp/WoeUSB-ng"
pip3 install "${pip_flags[@]}" --no-deps .
pip3 install "${pip_flags[@]}" termcolor

echo
echo "OK: $(command -v woeusb)"
woeusb --version 2>/dev/null || woeusb --help 2>&1 | head -3
