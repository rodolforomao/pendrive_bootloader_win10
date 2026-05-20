# Pendrive bootável Windows 10 — Dell Inspiron 15 5502

## O problema que você teve

A mensagem **"Está faltando um driver de mídia… USB, DVD ou disco"** no instalador do Windows **quase nunca** é falta de driver do SSD. No Inspiron 15 5502 costuma ser:

1. Pendrive criado no Linux com **"Restaurar imagem de disco"** (Discos), **dd** ou **Balena Etcher** — o instalador inicia e **perde o pendrive**.
2. **RAID ON** na BIOS (use **AHCI/NVMe**).
3. Porta **USB 3.0** (tente USB 2.0).
4. Pendrive ruim ou muito cheio.

Copiar só os arquivos da ISO para um pendrive FAT32 **não boota**.

## O que você já tem

| Item | Caminho |
|------|---------|
| ISO Windows 10 PT-BR 22H2 | `files/Win10_22H2_BrazilianPortuguese_x64v1.iso` (~5,5 GB, bootável) |
| Drivers Dell 5502 | `files/*.EXE` |
| Pendrive detectado | `/dev/sda` (~8 GB) — **confirme** antes de gravar |

Os drivers da Dell **não vão no mesmo pendrive que a ISO** para instalar (só se quiser guardar cópia). Para instalar, basta **um** pendrive bootável feito corretamente.

## Solução: gravar com WoeUSB-ng

No terminal, na pasta do projeto:

```bash
cd /home/black/Desktop/tmp/windows_bootable
chmod +x criar-pendrive-windows.sh
sudo ./criar-pendrive-windows.sh
```

Quando pedir o dispositivo, digite **`/dev/sda`** (ou o que `lsblk` mostrar para o pendrive USB — **nunca** `nvme`).

Confirme digitando **`SIM`**.

O script:

- instala **WoeUSB-ng** se faltar;
- grava a ISO em modo **UEFI + NTFS** (compatível com `install.wim` grande);
- copia drivers de **Wi‑Fi** para a pasta `Dell-Inspiron-5502-drivers` no pendrive (só por precaução).

Tempo estimado: **15–40 minutos**.

### Erro wxPython / pipx (GUI)

Se aparecer `failed building wxWidgets` ou `pip failed to build package: wxPython`, **não use pipx**. A GUI não é necessária. Instale só o CLI:

```bash
sudo ./instalar-woeusb-cli.sh
```

Ou manualmente:

```bash
sudo apt install -y git p7zip-full python3-pip grub-efi-amd64-bin grub-pc-bin \
  parted dosfstools ntfs-3g wimtools
tmp=$(mktemp -d) && git clone --depth 1 https://github.com/WoeUSB/WoeUSB-ng.git "$tmp/WoeUSB-ng"
cd "$tmp/WoeUSB-ng"
sudo pip3 install --break-system-packages --no-deps .
sudo pip3 install --break-system-packages termcolor
```

Desmonte o pendrive:

```bash
sudo umount /dev/sda1
```

Grave:

```bash
sudo woeusb --device \
  /home/black/Desktop/tmp/windows_bootable/files/Win10_22H2_BrazilianPortuguese_x64v1.iso \
  /dev/sda --tgtfs NTFS
```

## BIOS no Inspiron 15 5502

1. Ligue com **F2**.
2. **Storage** / **SATA Operation** → **AHCI/NVMe** (não RAID ON).
3. **F10** para salvar.
4. **F12** → boot **UEFI:** nome do pendrive.

Se ainda pedir driver de mídia:

- Troque para porta **USB 2.0** (geralmente preta).
- **Secure Boot** → **Off** na BIOS, tente de novo.
- Na tela do erro: retire o pendrive, mude de porta, **Voltar** → **Avançar**.
- Use **outro pendrive** (SanDisk/Kingston, 8 GB+).

## Durante a instalação do Windows

- **Apague todas** as partições do disco interno.
- Selecione **Espaço não alocado** → **Avançar**.
- Não precisa carregar driver Intel RST se a BIOS está em **AHCI/NVMe**.

## Depois do Windows instalado

1. Conecte à internet.
2. **Windows Update** instala a maior parte dos drivers.
3. Se faltar algo, use os `.EXE` em `files/` ou o site Dell do modelo 5502.

## Pendrive de drivers (opcional)

O segundo pendrive só com drivers **não substitui** o pendrive bootável da ISO. Pode guardar os `.EXE` para depois da instalação; o instalador do Windows **não** usa essa pasta para o erro de “driver de mídia”.

## Alternativa mais confiável

Em qualquer PC com **Windows**: [Media Creation Tool](https://www.microsoft.com/pt-br/software-download/windows10) — cria o pendrive oficial da Microsoft.
