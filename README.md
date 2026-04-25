# NixOS GPU Dev Environment

Environnement de développement reproductible pour LLM / Python / CUDA
basé sur NixOS, déployable en bare-metal ou Docker.

## Stack

| Composant | Version |
|-----------|---------|
| NixOS | 24.11 |
| CUDA | 12.3 |
| Python | 3.12 |
| uv | latest |
| Drivers NVIDIA | 545.x (RTX 3070) |

## Installation Bare-Metal

### Prérequis
- Live USB NixOS minimal (télécharger sur https://nixos.org/download)
- Connexion internet
- BIOS en mode UEFI
- Espace disque libre sur le disque cible (120GB recommandé)

### Étapes

```bash
# 1. Booter depuis le live USB NixOS
# 2. Cloner ce repo
git clone <repo-url> /tmp/nixos-config
cd /tmp/nixos-config

# 3. Identifier les disques disponibles
bash scripts/discover-disk.sh

# 4. Éditer disk-config.nix avec le bon device
vim hosts/bare-metal/disk-config.nix
# → modifier diskDevice = "/dev/XXX"

# 5. Lancer l'installation
bash scripts/install-usb.sh