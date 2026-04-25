# docker/Dockerfile
# Image NixOS GPU Dev Environment
# Build : docker build -t nixos-gpu-devenv .
# Run GPU : docker run --gpus all -it nixos-gpu-devenv
#
# PRÉREQUIS HOST (Windows Docker Desktop WSL2) :
#   1. NVIDIA Driver >= 525 installé sur Windows
#   2. NVIDIA Container Toolkit dans WSL2 :
#      distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
#      curl -s -L https://nvidia.github.io/libnvidia-container/gpgkey | sudo apt-key add -
#      curl -s -L https://nvidia.github.io/libnvidia-container/$distribution/libnvidia-container.list \
#        | sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list
#      sudo apt-get update && sudo apt-get install -y nvidia-container-toolkit
#      sudo nvidia-ctk runtime configure --runtime=docker
#      sudo service docker restart

# ── Stage 1 : base CUDA NVIDIA officielle ──────────────────────────────────
# On part de l'image CUDA officielle NVIDIA pour garantir la compatibilité
# driver host ↔ runtime container
FROM nvidia/cuda:12.3.2-cudnn9-devel-ubuntu22.04 AS cuda-base

# Évite les prompts interactifs apt
ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Europe/Paris

# ── Stage 2 : installation Nix dans le container ───────────────────────────
FROM cuda-base AS nix-builder

# Dépendances système minimales
RUN apt-get update && apt-get install -y \
    curl \
    xz-utils \
    git \
    sudo \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Installation Nix (mode single-user pour Docker)
RUN curl -L https://nixos.org/nix/install | sh -s -- --no-daemon

ENV PATH="/root/.nix-profile/bin:${PATH}"
ENV NIX_PATH="nixpkgs=channel:nixos-24.11"

# Activer les flakes
RUN mkdir -p /root/.config/nix && echo \
    "experimental-features = nix-command flakes" \
    > /root/.config/nix/nix.conf

# ── Stage 3 : installation des outils via Nix ──────────────────────────────
FROM nix-builder AS tools-builder

# Copier le flake pour utiliser le même canal que bare-metal
COPY flake.nix flake.lock /workspace/
WORKDIR /workspace

# Installer les outils depuis nixpkgs
# Séparé en layers pour optimiser le cache Docker
RUN . /root/.nix-profile/etc/profile.d/nix.sh && \
    nix profile install nixpkgs#git nixpkgs#tmux nixpkgs#htop

RUN . /root/.nix-profile/etc/profile.d/nix.sh && \
    nix profile install nixpkgs#uv nixpkgs#python312 nixpkgs#ruff

RUN . /root/.nix-profile/etc/profile.d/nix.sh && \
    nix profile install nixpkgs#kubectl nixpkgs#terraform nixpkgs#helm

RUN . /root/.nix-profile/etc/profile.d/nix.sh && \
    nix profile install nixpkgs#nodejs_20 nixpkgs#jq nixpkgs#ripgrep

# ── Stage 4 : image finale ─────────────────────────────────────────────────
FROM cuda-base AS final

# Copier le profil Nix depuis le builder
COPY --from=tools-builder /root/.nix-profile /root/.nix-profile
COPY --from=tools-builder /nix /nix

# Variables d'environnement CUDA + Nix
ENV PATH="/root/.nix-profile/bin:/usr/local/cuda/bin:${PATH}"
ENV LD_LIBRARY_PATH="/usr/local/cuda/lib64:/usr/local/cuda/extras/CUPTI/lib64:${LD_LIBRARY_PATH}"
ENV CUDA_HOME="/usr/local/cuda"
ENV NVIDIA_VISIBLE_DEVICES="all"
ENV NVIDIA_DRIVER_CAPABILITIES="compute,utility"

# Installation Claude Code
RUN curl -fsSL https://claude.ai/install.sh | bash || true

# Skills Claude Code depuis gist
# ⚠️  PLACEHOLDER : remplacer par l'URL réelle
ARG CLAUDE_SKILLS_GIST="https://gist.github.com/PLACEHOLDER/PLACEHOLDER.git"
RUN mkdir -p /root/.claude/skills && \
    git clone ${CLAUDE_SKILLS_GIST} /tmp/claude-skills && \
    cp -r /tmp/claude-skills/* /root/.claude/skills/ && \
    rm -rf /tmp/claude-skills || true

# Configuration uv
RUN mkdir -p /root/.config/uv && cat > /root/.config/uv/uv.toml << 'EOF'
[pip]
index-url = "https://pypi.org/simple"
extra-index-url = ["https://download.pytorch.org/whl/cu121"]
EOF

# Répertoire de travail
WORKDIR /workspace
VOLUME ["/workspace", "/root/.cache/uv"]

# Script d'entrée
COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
CMD ["/bin/bash"]