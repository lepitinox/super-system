# modules/gpu.nix
# Configuration NVIDIA RTX 3070 + CUDA
# Drivers propriétaires requis pour l'inférence LLM

{ config, pkgs, ... }:

{
  # ─── Drivers NVIDIA ────────────────────────────────────────────────────────
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    # modesetting : requis pour Wayland et accélération graphique correcte
    modesetting.enable = true;

    # Gestion d'énergie — désactivée pour maximiser perf compute
    powerManagement.enable = false;
    powerManagement.finegrained = false;

    # Driver open-source kernel (expérimental, déconseillé pour compute)
    # RTX 3070 (Ampere) supporte le driver open mais CUDA perf < propriétaire
    open = false;

    # nvidia-settings : outil GUI de configuration GPU
    nvidiaSettings = true;

    # Version du driver — 545.x = dernière stable pour RTX 30xx
    # Supporte CUDA 12.3
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  # ─── CUDA Toolkit ──────────────────────────────────────────────────────────
  hardware.opengl = {
    enable = true;
    driSupport = true;
    driSupport32Bit = true;  # requis pour certaines libs CUDA 32-bit
  };

  environment.systemPackages = with pkgs; [
    # CUDA Toolkit complet
    cudaPackages.cudatoolkit        # nvcc, cuda headers, libs
    cudaPackages.cuda_cudart        # CUDA runtime
    cudaPackages.libcublas          # BLAS sur GPU (PyTorch, etc.)
    cudaPackages.libcurand          # générateur nombres aléatoires GPU
    cudaPackages.cudnn              # Deep Neural Networks (inférence LLM)
    cudaPackages.tensorrt           # Optimisation inférence NVIDIA

    # Outils de diagnostic et monitoring
    nvtopPackages.nvidia            # monitoring GPU (comme htop pour GPU)
    cudaPackages.cuda_nvcc          # compilateur CUDA

    # Librairies système NVIDIA
    linuxPackages.nvidia_x11        # drivers X11 (accès depuis user space)
  ];

  # Variables d'environnement CUDA — disponibles globalement
  environment.variables = {
    CUDA_PATH     = "${pkgs.cudaPackages.cudatoolkit}";
    CUDA_HOME     = "${pkgs.cudaPackages.cudatoolkit}";
    LD_LIBRARY_PATH = lib.mkForce (lib.makeLibraryPath [
      pkgs.cudaPackages.cudatoolkit
      pkgs.cudaPackages.cuda_cudart
      pkgs.cudaPackages.libcublas
      pkgs.cudaPackages.cudnn
      "/run/opengl-driver/lib"  # libs NVIDIA runtime
    ]);
  };
}