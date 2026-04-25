# modules/python.nix
# Python 3.12 + uv comme gestionnaire d'environnements isolés
#
# PHILOSOPHIE :
#   Nix gère : python3, uv, outils système
#   uv gère  : les venvs projet, les packages PyPI
#   → séparation claire, pas de conflit

{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    # ── Python runtime ───────────────────────────────────────────────────────
    python312          # Python 3.12 — LTS, compatible llama.cpp, vllm, etc.
    python312Packages.pip  # bootstrap uniquement, uv prend le relais

    # ── uv — gestionnaire de venvs ultra-rapide ───────────────────────────
    # Remplace pip + venv + pyenv en un seul outil
    # Usage : uv venv .venv && uv pip install torch
    uv

    # ── Outils de développement Python ───────────────────────────────────
    ruff              # linter + formatter Python (remplace black + flake8)
    mypy              # type checking statique
    pyright           # LSP Python (utilisé par VS Code et PyCharm)

    # ── Outils LLM système ───────────────────────────────────────────────
    # Note : les frameworks LLM (vllm, llama-cpp, ollama) sont installés
    # par uv dans des venvs projets — pas en global pour éviter conflits CUDA
    ollama            # serveur LLM local, détection GPU automatique

    # ── Jupyter (global, accessible depuis tous les venvs) ────────────────
    python312Packages.jupyterlab
    python312Packages.ipykernel

    # ── Utilitaires data ─────────────────────────────────────────────────
    python312Packages.polars    # dataframes ultra-rapides
    python312Packages.duckdb    # SQL analytique in-process
  ];

  # ─── Ollama service (serveur LLM persistant) ──────────────────────────────
  services.ollama = {
    enable = true;
    acceleration = "cuda";   # utilise le GPU automatiquement
    # Modèles stockés dans /data pour persistence
    home = "/data/ollama";
  };

  # ─── Configuration uv globale ─────────────────────────────────────────────
  # Fichier de config uv par défaut pour tous les projets
  environment.etc."uv/uv.toml".text = ''
    # Configuration uv globale — peut être surchargée par projet
    [pip]
    # Index PyPI avec support wheels CUDA
    index-url = "https://pypi.org/simple"
    extra-index-url = [
      "https://download.pytorch.org/whl/cu121",  # PyTorch CUDA 12.1
    ]

    [venv]
    # Python par défaut pour les nouveaux venvs
    python = "python3.12"
  '';
}