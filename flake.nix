# flake.nix — Point d'entrée unique de l'environnement
# Documentation Nix Flakes : https://nixos.wiki/wiki/Flakes
#
# STRUCTURE DES OUTPUTS :
#   nixosConfigurations.bare-metal  → système installé sur la machine
#   nixosConfigurations.docker      → système minimal pour image container
#   packages.x86_64-linux.dockerImage → image Docker buildable via nix build

{
  description = "NixOS GPU Dev Environment — LLM / Python / CUDA";

  # ─── INPUTS : sources versionnées et verrouillées dans flake.lock ──────────
  inputs = {
    # Canal nixpkgs stable — contient CUDA 12.x, drivers NVIDIA 545+
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.11";

    # home-manager : gestion des dotfiles et config utilisateur
    home-manager = {
      url = "github:nix-community/home-manager/release-24.11";
      inputs.nixpkgs.follows = "nixpkgs"; # même version que nixpkgs
    };

    # disko : partitionnement déclaratif (remplace fdisk/parted manuel)
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # impermanence : racine système éphémère, /data persistant
    impermanence.url = "github:nix-community/impermanence";
  };

  # ─── OUTPUTS : ce que ce flake produit ────────────────────────────────────
  outputs = { self, nixpkgs, home-manager, disko, impermanence }:
  let
    system = "x86_64-linux";
    pkgs = import nixpkgs {
      inherit system;
      config = {
        allowUnfree = true;       # requis pour drivers NVIDIA et CUDA
        cudaSupport = true;       # active les variantes CUDA des paquets
      };
    };

    # Utilisateur unique — modifier ici si changement de username
    username = "devuser";

  in {

    # ── 1. Configuration bare-metal (installation sur disque machine) ────────
    nixosConfigurations.bare-metal = nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = { inherit username; };
      modules = [
        disko.nixosModules.disko
        impermanence.nixosModules.impermanence
        home-manager.nixosModules.home-manager

        ./hosts/bare-metal/default.nix
        ./hosts/bare-metal/disk-config.nix
        ./modules/gpu.nix
        ./modules/python.nix
        ./modules/devtools.nix
        ./modules/vscode.nix
        ./modules/pycharm.nix
        ./modules/persistence.nix

        # Configuration home-manager inline
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.users.${username} = import ./home/user.nix;
          home-manager.extraSpecialArgs = { inherit username; };
        }
      ];
    };

    # ── 2. Configuration Docker (système NixOS minimal pour container) ───────
    nixosConfigurations.docker = nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = { inherit username; };
      modules = [
        ./hosts/docker/default.nix
        ./modules/gpu.nix
        ./modules/python.nix
        ./modules/devtools.nix
      ];
    };

    # ── 3. Image Docker buildable : nix build .#dockerImage ─────────────────
    packages.${system}.dockerImage = pkgs.dockerTools.buildLayeredImage {
      name = "nixos-gpu-devenv";
      tag = "latest";
      # Les layers sont générés depuis la closure Nix → cache optimal
      contents = [
        pkgs.bashInteractive
        pkgs.coreutils
        pkgs.git
        pkgs.uv
        pkgs.python312
        pkgs.tmux
        pkgs.curl
        pkgs.kubectl
        pkgs.terraform
      ];
      config = {
        Cmd = [ "/bin/bash" ];
        Env = [
          "PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
          "NVIDIA_VISIBLE_DEVICES=all"
          "NVIDIA_DRIVER_CAPABILITIES=compute,utility"
        ];
      };
    };

    # ── 4. Dev shell : nix develop (utile pour contribuer au repo lui-même) ──
    devShells.${system}.default = pkgs.mkShell {
      packages = [ pkgs.nixfmt-rfc-style pkgs.nil ];
      shellHook = ''
        echo "🛠  NixOS GPU DevEnv — shell de contribution"
        echo "   nixfmt flake.nix  → formate les fichiers nix"
        echo "   nil               → LSP pour les fichiers nix"
      '';
    };
  };
}