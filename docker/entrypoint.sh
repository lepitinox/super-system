#!/bin/bash
# docker/entrypoint.sh
# Point d'entrée du container — validation GPU + environnement

set -e

echo "╔══════════════════════════════════════════════════╗"
echo "║      NixOS GPU Dev Environment                  ║"
echo "╚══════════════════════════════════════════════════╝"

# ── Validation GPU ────────────────────────────────────────────────────────
if command -v nvidia-smi &> /dev/null; then
    echo ""
    echo "🟢 GPU détecté :"
    nvidia-smi --query-gpu=name,driver_version,memory.total,temperature.gpu \
               --format=csv,noheader | \
    awk -F',' '{printf "   %s | Driver: %s | RAM: %s | Temp: %s\n", $1,$2,$3,$4}'
    echo ""
else
    echo "🟡 Aucun GPU détecté — mode CPU uniquement"
    echo "   (normal en CI/CD sans GPU passthrough)"
    echo ""
fi

# ── Validation CUDA ───────────────────────────────────────────────────────
if python3 -c "import torch; print('🟢 PyTorch CUDA:', torch.cuda.is_available())" \
   2>/dev/null; then
    true
else
    echo "ℹ️  PyTorch non installé globalement"
    echo "   Utiliser : uv pip install torch --index-url https://download.pytorch.org/whl/cu121"
fi

# ── Info environnement ────────────────────────────────────────────────────
echo "📦 Environnement :"
echo "   Python : $(python3 --version)"
echo "   uv     : $(uv --version)"
echo "   CUDA   : ${CUDA_HOME:-non défini}"
echo ""
echo "💡 Commandes utiles :"
echo "   uv venv .venv && source .venv/bin/activate"
echo "   uv pip install torch --index-url https://download.pytorch.org/whl/cu121"
echo "   nvidia-smi"
echo ""

# Exécuter la commande passée au container
exec "$@"