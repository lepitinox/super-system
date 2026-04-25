# modules/devtools.nix
# Outillage développeur : git, tmux, kubectl, terraform,
# docker-in-docker, claude-code

{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    # ── Git & versioning ─────────────────────────────────────────────────────
    git
    git-lfs            # Large File Storage — pour les modèles LLM
    gh                 # GitHub CLI
    lazygit            # TUI git

    # ── Terminal & productivité ───────────────────────────────────────────
    tmux
    htop
    btop               # htop amélioré avec graphs GPU/CPU/RAM
    zsh
    fzf                # fuzzy finder
    ripgrep            # grep ultra-rapide (rg)
    bat                # cat avec syntax highlighting
    eza                # ls moderne (remplace exa)
    fd                 # find moderne
    jq                 # manipulation JSON
    yq                 # manipulation YAML
    tree

    # ── Réseau & diagnostic ───────────────────────────────────────────────
    curl
    wget
    httpie             # curl user-friendly
    nmap
    netcat-gnu

    # ── Kubernetes ────────────────────────────────────────────────────────
    kubectl
    kubectx            # switch contextes k8s facilement
    helm               # package manager k8s
    k9s                # TUI Kubernetes
    kind               # kubernetes in docker (local clusters)

    # ── Infrastructure as Code ────────────────────────────────────────────
    terraform
    terragrunt         # wrapper terraform pour DRY configs
    ansible

    # ── Container tools ───────────────────────────────────────────────────
    docker-compose     # docker compose v2
    dive               # analyse layers Docker
    skopeo             # manipulation d'images sans daemon

    # ── Langages runtime (requis par certains outils) ─────────────────────
    nodejs_20          # requis pour claude-code (npm/npx)
    nodePackages.npm

    # ── Secrets & sécurité ────────────────────────────────────────────────
    age                # chiffrement moderne (alternative à GPG)
    sops               # secrets management avec age/GPG
    _1password-cli     # op CLI si usage 1Password

    # ── Divers ────────────────────────────────────────────────────────────
    unzip
    zip
    rsync
    file
    which
  ];

  # ─── Docker-in-Docker configuration ───────────────────────────────────────
  # Permet de lancer des containers depuis l'intérieur d'un container
  virtualisation.docker = {
    enable = true;
    enableNvidia = true;
    daemon.settings = {
      # Registry locale (port 5000) déclarée comme insecure
      # → permet push/pull sans TLS sur le réseau local
      "insecure-registries" = [ "localhost:5000" "127.0.0.1:5000" ];

      # Stockage des images Docker dans /data pour persistence
      "data-root" = "/data/docker";

      # Optimisation pour workloads ML — augmente les ressources partagées
      "default-shm-size" = "2g";
    };
  };

  # ─── Registry Docker locale ───────────────────────────────────────────────
  # Container registry local pour stocker les images buildées en CI/CD
  virtualisation.oci-containers.containers.registry = {
    image = "registry:2";
    ports = [ "5000:5000" ];
    volumes = [ "/data/registry:/var/lib/registry" ];
    autoStart = true;
  };

  # ─── Claude Code installation ─────────────────────────────────────────────
  # Installé via script officiel (curl) au premier boot
  # Les skills sont déployés depuis le gist configuré
  system.activationScripts.claudeCode = ''
    # Installation Claude Code si absent
    if ! command -v claude &> /dev/null; then
      echo "📦 Installation Claude Code..."
      curl -fsSL https://claude.ai/install.sh | bash
    fi

    # Déploiement des skills depuis le gist
    # ⚠️  PLACEHOLDER : remplacer GIST_URL par l'URL réelle du gist
    GIST_URL="https://gist.github.com/PLACEHOLDER/PLACEHOLDER.git"
    SKILLS_DIR="/home/devuser/.claude/skills"

    mkdir -p "$SKILLS_DIR"

    if [ ! -d "$SKILLS_DIR/.git" ]; then
      echo "📥 Téléchargement des skills Claude Code..."
      git clone "$GIST_URL" /tmp/claude-skills-tmp
      cp -r /tmp/claude-skills-tmp/* "$SKILLS_DIR/"
      rm -rf /tmp/claude-skills-tmp
      chown -R devuser:devuser "/home/devuser/.claude"
      echo "✅ Skills Claude Code installés"
    fi
  '';

  # ─── tmux configuration globale ───────────────────────────────────────────
  environment.etc."tmux.conf".text = ''
    # Prefix : Ctrl+a (plus ergonomique que Ctrl+b)
    set -g prefix C-a
    unbind C-b
    bind C-a send-prefix

    # Fenêtres et panes
    set -g mouse on
    set -g history-limit 50000
    set -g base-index 1
    setw -g pane-base-index 1

    # Status bar avec info GPU
    set -g status-right '#(nvidia-smi --query-gpu=utilization.gpu,memory.used --format=csv,noheader,nounits | awk -F", " "{print \"GPU: \"$1\"% MEM: \"$2\"MB\"}") | %H:%M'
    set -g status-right-length 60
    set -g status-interval 5

    # Couleurs
    set -g default-terminal "screen-256color"
  '';
}