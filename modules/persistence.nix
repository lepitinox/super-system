# modules/persistence.nix
# Gestion de la persistence avec le module impermanence
#
# PRINCIPE :
#   / (root) → reconstruit depuis Nix à chaque boot (état propre garanti)
#   /data    → partition persistante (home, projets, modèles, docker)
#
# Tout ce qui doit survivre au reboot EST LISTÉ ICI explicitement.
# C'est le contrat de persistence de ce système.

{ ... }:

{
  environment.persistence."/data/system" = {
    hideMounts = true;  # cache les bind mounts dans df/lsblk

    # ── Répertoires système persistants ─────────────────────────────────
    directories = [
      "/var/log"           # logs système
      "/var/lib/docker"    # données Docker (images, volumes)
      "/var/lib/nixos"     # état NixOS (users, groupes)
      "/var/lib/ollama"    # modèles Ollama
      "/etc/NetworkManager/system-connections"  # connexions WiFi/réseau
      "/etc/ssh"           # clés SSH serveur (stable entre reboots)
    ];

    # ── Fichiers système persistants ────────────────────────────────────
    files = [
      "/etc/machine-id"    # identifiant machine unique (requis systemd)
      "/etc/adjtime"       # synchronisation horloge matérielle
    ];
  };

  # ─── Home utilisateur persistant ──────────────────────────────────────────
  # /home/devuser est un bind mount vers /data/home/devuser
  # Déclaré dans disk-config.nix (fileSystems."/home")
  # Ici on liste ce qui est persistant AU NIVEAU utilisateur
  home-manager.users.devuser.home.persistence."/data/home/devuser" = {
    allowOther = false;
    directories = [
      "projects"            # code source
      ".config"             # configurations applicatives
      ".local/share"        # données applicatives
      ".ssh"                # clés SSH client
      ".claude"             # config + skills Claude Code
      ".kube"               # contextes Kubernetes
      ".terraform.d"        # credentials Terraform
      ".cache/uv"           # cache uv (évite re-téléchargement packages)
      "models"              # modèles LLM téléchargés manuellement
    ];
    files = [
      ".gitconfig"          # config git globale
      ".zsh_history"        # historique shell
      ".bashrc"             # au cas où bash est utilisé
    ];
  };
}