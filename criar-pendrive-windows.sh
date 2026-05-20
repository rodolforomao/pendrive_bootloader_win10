#!/usr/bin/env bash
# Cria pendrive bootável Windows 10 para Dell Inspiron 15 5502 (UEFI).
# Resolve o erro "Está faltando um driver de mídia" causado por gravar ISO
# com "Restaurar imagem de disco" / dd / Etcher no Linux.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ISO="${ISO:-$SCRIPT_DIR/files/Win10_22H2_BrazilianPortuguese_x64v1.iso}"
DRIVERS_DIR="${DRIVERS_DIR:-$SCRIPT_DIR/files}"

die() { echo "ERRO: $*" >&2; exit 1; }
need_root() { [[ "${EUID:-$(id -u)}" -eq 0 ]] || die "Execute com sudo: sudo $0"; }

echo "=== Pendrive bootável Windows 10 (WoeUSB-ng) ==="
echo

[[ -f "$ISO" ]] || die "ISO não encontrada: $ISO"
file "$ISO" | grep -qi 'bootable' || die "ISO não parece bootável: $ISO"

echo "ISO: $ISO ($(du -h "$ISO" | cut -f1))"
echo
echo "Dispositivos USB conectados:"
lsblk -o NAME,SIZE,TYPE,TRAN,MODEL,MOUNTPOINT | grep -E '^(NAME|sd)' || true
echo

if [[ -z "${USB_DEV:-}" ]]; then
  echo "Defina o pendrive (ex.: /dev/sda). ATENÇÃO: todo o conteúdo será apagado."
  read -r -p "Dispositivo do pendrive [ex. /dev/sda]: " USB_DEV
fi

[[ -n "$USB_DEV" ]] || die "USB_DEV vazio"
[[ "$USB_DEV" =~ ^/dev/sd[a-z]$ ]] || die "Use apenas /dev/sdX (ex. /dev/sda), não partição (/dev/sda1)"

case "$USB_DEV" in
  /dev/nvme*|/dev/mmcblk*) die "Recusado: $USB_DEV parece disco interno, não pendrive." ;;
esac

read -r -p "CONFIRMA apagar $USB_DEV e gravar Windows? (digite SIM): " ok
[[ "$ok" == "SIM" ]] || die "Cancelado."

need_root

install_woeusb() {
  if command -v woeusb >/dev/null 2>&1; then
    return 0
  fi
  echo "Instalando dependências e WoeUSB-ng (somente CLI, sem GUI/wxPython)..."
  apt-get update -qq
  apt-get install -y \
    git p7zip-full python3-pip \
    grub-efi-amd64-bin grub-pc-bin parted dosfstools ntfs-3g wimtools

  local tmp repo pip_flags=()
  if python3 -c 'import sys; sys.exit(0)' 2>/dev/null; then
    pip_flags=(--break-system-packages)
  fi

  tmp="$(mktemp -d)"
  repo="$tmp/WoeUSB-ng"
  git clone --depth 1 https://github.com/WoeUSB/WoeUSB-ng.git "$repo"
  cd "$repo"
  # Evita compilar wxPython (só a interface gráfica precisa; o comando woeusb não usa)
  pip3 install "${pip_flags[@]}" --no-deps .
  pip3 install "${pip_flags[@]}" termcolor
  cd - >/dev/null
  rm -rf "$tmp"

  hash -r 2>/dev/null || true
  command -v woeusb >/dev/null 2>&1 || die "woeusb não instalado após instalação CLI."
  echo "WoeUSB-ng CLI instalado: $(command -v woeusb)"
}

install_woeusb

echo "Desmontando partições em $USB_DEV..."
while read -r part _; do
  [[ -n "$part" ]] && umount "$part" 2>/dev/null || true
done < <(lsblk -ln -o NAME "$USB_DEV" | tail -n +2 | sed "s|^|/dev/|")

echo "Gravando ISO (pode levar 15–40 min)..."
# --tgtfs NTFS: necessário para install.wim > 4 GB (Windows 10)
woeusb --device "$ISO" "$USB_DEV" --target-filesystem NTFS

echo
echo "Copiando drivers de rede (opcional, para instalação)..."
PART="${USB_DEV}1"
mkdir -p /mnt/winusb
if mount -t ntfs3 "$PART" /mnt/winusb 2>/dev/null || mount -t ntfs "$PART" /mnt/winusb; then
  DEST="/mnt/winusb/Dell-Inspiron-5502-drivers"
  mkdir -p "$DEST"
  for f in \
    "Intel-BE200-BE202-AX411-AX211-AX210-AX201-AX200-9560-9462-9260_4GTDX_WIN_23.90.0.2_A58_02.EXE" \
    "Killer-BE1750-AX1690-AX1675-AX1650-and-Intel-BE202-BE201-BE200-AX411-AX211-AX210-AX201-AX200-9560-9462-9260_P766C_WIN64_23.90.0.8_A51_03.EXE" \
    "Qualcomm-QCA61x4A-QCA9377-Wi-Fi-and-Bluetooth-Driver_357C5_WIN_12.0.0.1257_A49_04.EXE" \
    "Intel-Rapid-Storage-Technology-Driver_88DM9_WIN64_18.7.6.1010_A00_01.EXE"
  do
    if [[ -f "$DRIVERS_DIR/$f" ]]; then
      cp -v "$DRIVERS_DIR/$f" "$DEST/"
    fi
  done
  sync
  umount /mnt/winusb
  echo "Drivers copiados para: Dell-Inspiron-5502-drivers (na raiz do pendrive)"
else
  echo "Aviso: não foi possível montar $PART para copiar drivers (instale depois no Windows)."
fi

echo
echo "=== Concluído ==="
lsblk "$USB_DEV"
echo
echo "No Dell Inspiron 15 5502:"
echo "  1. BIOS (F2): Storage → SATA Operation → AHCI/NVMe"
echo "  2. F12 → UEFI: <nome do pendrive>"
echo "  3. Se pedir driver de mídia: use porta USB 2.0 (preta) ou desative Secure Boot (F2)"
echo "  4. Apague todas as partições do SSD → Espaço não alocado → Avançar"
