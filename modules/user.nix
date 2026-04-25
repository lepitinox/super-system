# home/user.nix — Configuration home-manager de l'utilisateur devuser
# Gère : zsh, aliases, prompt, direnv, git global

{ pkgs, username, ... }:

{
  home.username = username;
  home.homeDirectory = "/home/${username}";
  home.stateVersion = "24.11";

  # ─── Packages utilisateur (en plus des paquets système) ───────────────────
  home.packages = with pkgs; [
    # Outils supplémentaires user-space
    gh            # GitHub CLI
    lazygit
    python312Packages.ipython  # REPL Python enrichi
  ];

  # ─── Zsh ──────────────────────────────────────────────────────────────────
  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    enableCompletion = true;

    oh-my-zsh = {
      enable = true;
      theme = "robbyrussell";
      plugins = [ "git" "docker" "kubectl" "terraform" "fzf" "tmux" ];
    };

    # ── Aliases ───────────────────────────────────────────────────────────
    shellAliases = {
      # Navigation
      ll    = "eza -la --icons";
      lt    = "eza --tree --icons -L 3";
      cat   = "bat";
      grep  = "rg";
      find  = "fd";

      # Git
      g     = "git";
      gs    = "git status";
      gl    = "lazygit";

      # Python / uv
      py    = "python3";
      venv  = "uv venv .venv && source .venv/bin/activate";
      pipi  = "uv pip install";
      pipu  = "uv pip install --upgrade";

      # GPU monitoring
      gpu   = "nvtop";
      gpus  = "nvidia-smi";
      gpuw  = "watch -n 1 nvidia-smi";

      # Docker
      d     = "docker";
      dc    = "docker compose";
      dps   = "docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'";

      # Kubernetes
      k     = "kubectl";
      kns   = "kubectx";

      # NixOS
      rebuild = "sudo nixos-rebuild switch --flake /etc/nixos#bare-metal";
      update  = "sudo nix flake update /etc/nixos && rebuild";

      # LLM
      ollama-gpu = "OLLAMA_GPU_LAYERS=999 ollama run";
    };

    # ── Variables d'environnement shell ──────────────────────────────────
    sessionVariables = {
      EDITOR      = "vim";
      VISUAL      = "code";
      PAGER       = "bat";
      FZF_DEFAULT_COMMAND = "fd --type f --hidden --follow";

      # uv : utilise le cache dans /data pour persistence
      UV_CACHE_DIR = "/data/home/${username}/.cache/uv";

      # Kubernetes
      KUBECONFIG  = "/home/${username}/.kube/config";
    };

    # ── Init shell ────────────────────────────────────────────────────────
    initExtra = ''
      # direnv : active/désactive automatiquement les envs par dossier
      eval "$(direnv hook zsh)"

      # uv : autocomplétion
      eval "$(uv generate-shell-completion zsh)"

      # Affichage info GPU au login
      echo ""
      echo "🖥️  $(hostname) — $(nvidia-smi --query-gpu=name --format=csv,noheader)"
      echo "   CUDA: $(nvcc --version 2>/dev/null | grep release | awk '{print $6}' | tr -d ',')"
      echo "   GPU Mem: $(nvidia-smi --query-gpu=memory.free,memory.total --format=csv,noheader)"
      echo ""
    '';
  };

  # ─── direnv ───────────────────────────────────────────────────────────────
  # Active automatiquement les venvs Python quand on entre dans un dossier
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;  # intégration Nix shells
  };

  # ─── Git global ───────────────────────────────────────────────────────────
  programs.git = {
    enable = true;
    # ⚠️  Modifier ces valeurs
    userName  = "Dev User";
    userEmail = "dev@example.com";

    extraConfig = {
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      core.autocrlf = "input";
    };

    # delta : diff viewer amélioré
    delta = {
      enable = true;
      options = {
        navigate    = true;
        side-by-side = true;
        line-numbers = true;
      };
    };
  };

  # ─── tmux user config ─────────────────────────────────────────────────────
  programs.tmux = {
    enable = true;
    shell  = "${pkgs.zsh}/bin/zsh";
    terminal = "screen-256color";
    historyLimit = 50000;
    mouse = true;
  };
}