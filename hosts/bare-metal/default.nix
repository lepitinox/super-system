# hosts/bare-metal/default.nix
# Configuration système principale pour installation bare-metal
{ config, pkgs, username, ... }:

{
  imports = [ ./hardware.nix ];

  # ─── Bootloader ────────────────────────────────────────────────────────────
  # systemd-boot : plus simple et fiable que GRUB sur UEFI moderne
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Kernel récent pour meilleur support i9-11900K + RTX 3070
  boot.kernelPackages = pkgs.linuxPackages_6_6;

  # Paramètres kernel pour performance GPU
  boot.kernelParams = [
    "nvidia-drm.modeset=1"   # requis pour Wayland/accélération
    "iommu=pt"               # performance IOMMU
  ];

  # ─── Réseau ────────────────────────────────────────────────────────────────
  networking.hostName = "gpu-devbox";
  networking.networkmanager.enable = true;

  # ─── Locale & Timezone ─────────────────────────────────────────────────────
  time.timeZone = "Europe/Paris";
  i18n.defaultLocale = "fr_FR.UTF-8";
  console.keyMap = "fr";

  # ─── Utilisateur ───────────────────────────────────────────────────────────
  users.users.${username} = {
    isNormalUser = true;
    description = "Dev User";
    extraGroups = [
      "wheel"          # sudo
      "networkmanager" # gestion réseau sans sudo
      "docker"         # accès Docker sans sudo
      "video"          # accès GPU
    ];
    shell = pkgs.zsh;
    # Mot de passe à changer au premier login : passwd devuser
    initialHashedPassword = "$6$rounds=500000$placeholder$changeme";
  };

  # Sudo sans mot de passe pour wheel (confort dev, à durcir si besoin)
  security.sudo.wheelNeedsPassword = false;

  # ─── Services système ──────────────────────────────────────────────────────
  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = false; # clé SSH uniquement
  };

  # Docker avec support GPU (nvidia-container-toolkit)
  virtualisation.docker = {
    enable = true;
    enableNvidia = true;   # active nvidia-container-toolkit automatiquement
  };

  # ─── Environnement global ──────────────────────────────────────────────────
  # Paquets disponibles pour tous les utilisateurs
  environment.systemPackages = with pkgs; [
    vim
    wget
    curl
    pciutils   # lspci — diagnostic hardware
    usbutils   # lsusb
    nvtopPackages.nvidia  # monitoring GPU temps réel
  ];

  # Variables d'environnement système
  environment.variables = {
    EDITOR = "vim";
    CUDA_PATH = "${pkgs.cudaPackages.cudatoolkit}";
  };

  # ─── Shell système ─────────────────────────────────────────────────────────
  programs.zsh.enable = true;

  # ─── Nix configuration ─────────────────────────────────────────────────────
  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      # Cache binaire Nix → évite de recompiler CUDA depuis les sources
      substituters = [
        "https://cache.nixos.org"
        "https://nix-community.cachix.org"
        "https://cuda-maintainers.cachix.org"  # cache CUDA communautaire
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCUSeBw="
        "cuda-maintainers.cachix.org-1:0dq3bujKpuEPMCX6U4WylrUDZ9JyUG0VpVZa7CNfq5E="
      ];
      auto-optimise-store = true;  # déduplique le store Nix
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  system.stateVersion = "24.11";
}