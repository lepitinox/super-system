#!/bin/bash
# scripts/install-usb.sh
# Guide d'installation NixOS sur partition dédiée
# Prérequis : booter depuis le live USB NixOS minimal

set -euo pipefail

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
BLUE='\033[0;34m'; NC='\033[0m'

info()    { echo -e "${BLUE}ℹ️  $1${NC}"; }
success() { echo -e "${GREEN}✅ $1${NC}"; }
warn()    { echo -e "${YELLOW}⚠️  $1${NC}"; }
error()   { echo -e "${RED}❌ $1${NC}"; exit 1; }

echo ""
echo "╔══════════════════════════════════════════════════╗"
echo "║   NixOS GPU DevEnv — Installation               ║"
echo "╚══════════════════════════════════════════════════╝"
echo ""

# ── Vérifications préalables ──────────────────────────────────────────────
info "Vérification du mode UEFI..."
[ -d /sys/firmware/efi ] || error "Ce système n'est pas en mode UEFI. Vérifier le BIOS."
success "Mode UEFI confirmé"

info "Vérification de la connectivité réseau..."
ping -c 1 cache.nixos.org &>/dev/null || error "Pas de connexion internet. Requis pour le téléchargement."
success "Réseau OK"

# ── Découverte des disques ────────────────────────────────────────────────
echo ""
warn "ÉTAPE 1 : Identification du disque cible"
echo ""
bash "$(dirname "$0")/discover-disk.sh"
echo ""

read -rp "Entrer le device disque cible (ex: /dev/nvme0n1) : " DISK_DEVICE
[ -b "$DISK_DEVICE" ] || error "Device $DISK_DEVICE introuvable"

echo ""
warn "CONFIRMATION FINALE"
echo "  Disque sélectionné : $DISK_DEVICE"
echo "  Nouvelles partitions seront créées sur ce disque"
echo "  Les partitions EXISTANTES seront préservées si GPT intact"
echo ""
read -rp "Confirmer (taper 'OUI' en majuscules) : " CONFIRM
[ "$CONFIRM" = "OUI" ] || error "Installation annulée"

# ── Mise à jour disk-config.nix avec le bon device ───────────────────────
info "Mise à jour de disk-config.nix..."
NIXOS_CONFIG_DIR="/mnt/nixos-config"

# Cloner le repo de configuration
read -rp "URL du repo git de configuration : " REPO_URL
git clone "$REPO_URL" "$NIXOS_CONFIG_DIR"

# Remplacer le placeholder device
sed -i "s|diskDevice = \"/dev/nvme0n1\"|diskDevice = \"$DISK_DEVICE\"|g" \
    "$NIXOS_CONFIG_DIR/hosts/bare-metal/disk-config.nix"

success "disk-config.nix mis à jour avec $DISK_DEVICE"

# ── Partitionnement via disko ─────────────────────────────────────────────
info "Partitionnement du disque via disko..."
nix --experimental-features "nix-command flakes" run \
    github:nix-community/disko -- \
    --mode disko \
    "$NIXOS_CONFIG_DIR/hosts/bare-metal/disk-config.nix"

success "Partitionnement terminé"

# ── Génération hardware-configuration ────────────────────────────────────
info "Génération de la configuration matérielle..."
nixos-generate-config --root /mnt --no-filesystems
cp /mnt/etc/nixos/hardware-configuration.nix \
   "$NIXOS_CONFIG_DIR/hosts/bare-metal/hardware.nix"
success "hardware.nix généré"

# ── Copie de la configuration ─────────────────────────────────────────────
info "Copie de la configuration NixOS..."
cp -r "$NIXOS_CONFIG_DIR" /mnt/etc/nixos/
success "Configuration copiée dans /mnt/etc/nixos/"

# ── Installation NixOS ────────────────────────────────────────────────────
info "Installation NixOS (peut prendre 20-40 minutes selon la connexion)..."
nixos-install --flake /mnt/etc/nixos#bare-metal --no-root-password

success "Installation terminée !"
echo ""
echo "╔══════════════════════════════════════════════════╗"
echo "║  Installation réussie !                         ║"
echo "║                                                  ║"
echo "║  Prochaines étapes :                            ║"
echo "║  1. reboot                                       ║"
echo "║  2. Se connecter en tant que devuser            ║"
echo "║  3. passwd devuser  (changer le mot de passe)   ║"
echo "║  4. nvidia-smi      (vérifier le GPU)           ║"
echo "║  5. gpu             (monitoring GPU)            ║"
echo "╚══════════════════════════════════════════════════╝"