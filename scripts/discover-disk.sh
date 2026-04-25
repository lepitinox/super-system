#!/bin/bash
# scripts/discover-disk.sh
# ⚠️  EXÉCUTER AVANT L'INSTALLATION pour identifier le bon disque
# Affiche un rapport clair de la topologie disque

echo "════════════════════════════════════════════════"
echo "  Découverte des disques — NixOS GPU DevEnv"
echo "  Exécuter depuis le live USB NixOS"
echo "════════════════════════════════════════════════"
echo ""

echo "── Disques disponibles ──────────────────────────"
lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT,MODEL | grep -v loop
echo ""

echo "── Table de partition détaillée ─────────────────"
fdisk -l 2>/dev/null | grep -E "^Disk /dev|^/dev"
echo ""

echo "── Espace libre par disque ──────────────────────"
for disk in $(lsblk -dn -o NAME | grep -v loop); do
    echo "  /dev/$disk :"
    parted /dev/$disk unit GB print free 2>/dev/null | grep "Free Space" || echo "    (pas d'espace libre détecté)"
done
echo ""

echo "── Partitions EFI existantes ────────────────────"
lsblk -o NAME,PARTTYPE,SIZE | grep -i "c12a7328-f81f-11d2-ba4b-00a0c93ec93b" || \
fdisk -l 2>/dev/null | grep "EFI" || echo "  Aucune partition EFI trouvée"
echo ""

echo "════════════════════════════════════════════════"
echo "  ACTION REQUISE :"
echo "  Éditer hosts/bare-metal/disk-config.nix"
echo "  et définir : diskDevice = \"/dev/XXX\";"
echo ""
echo "  ⚠️  NE PAS CHOISIR le disque contenant"
echo "  des données importantes sans backup !"
echo "════════════════════════════════════════════════"