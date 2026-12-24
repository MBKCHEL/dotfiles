{ config, pkgs, lib, ... }:

let
  gpuProfile = "amd";
in
{
  imports = [
    ./hardware-configuration.nix
  ];

  # --- Bootloader ---
  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 5;
  };
  boot.loader.efi.canTouchEfiVariables = true;

  # --- Graphics (AMD / NVIDIA / Intel) ---
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  boot.initrd.kernelModules = lib.mkMerge [
    (lib.mkIf (gpuProfile == "amd") [ "amdgpu" ])
    (lib.mkIf (gpuProfile == "nvidia") [ "nvidia" "nvidia_modeset" "nvidia_uvm" "nvidia_drm" ])
    (lib.mkIf (gpuProfile == "intel") [ "i915" ])
  ];

  services.xserver.videoDrivers = lib.mkMerge [
    (lib.mkIf (gpuProfile == "amd") [ "amdgpu" ])
    (lib.mkIf (gpuProfile == "nvidia") [ "nvidia" ])
    (lib.mkIf (gpuProfile == "intel") [ "modesetting" ])
  ];

  hardware.nvidia = lib.mkIf (gpuProfile == "nvidia") {
    modesetting.enable = true;
    powerManagement.enable = false;
    powerManagement.finegrained = false;
    open = true;
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  environment.variables = lib.mkMerge [
    (lib.mkIf (gpuProfile == "nvidia") {
      LIBVA_DRIVER_NAME = "nvidia";
      __GLX_VENDOR_LIBRARY_NAME = "nvidia";
      NVD_BACKEND = "direct";
    })
    (lib.mkIf (gpuProfile == "intel") {
      LIBVA_DRIVER_NAME = "iHD";
    })
    {
      PKG_CONFIG_PATH = lib.makeSearchPathOutput "dev" "lib/pkgconfig" (with pkgs; [
        alsa-lib
        wayland
        libxkbcommon
      ]);
      LD_LIBRARY_PATH = lib.makeLibraryPath (with pkgs; [
        wayland
        libxkbcommon
        libGL
        vulkan-loader
        alsa-lib
        libx11
        libxcursor
        libxi
        libxrandr
      ]);
    }
  ];

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      wayland
      libxkbcommon
      libGL
      vulkan-loader
      alsa-lib
      libx11
      libxcursor
      libxi
      libxrandr
    ];
  };

  # --- Wayland Compositor & Display Manager ---
  programs.niri.enable = true;
  programs.dconf.enable = true;

  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
  };

  # --- XDG Portals (Niri / Wayland) ---
  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
    ];
    config = {
      common = {
        default = [ "gtk" ];
      };
      niri = {
        default = [ "gnome" "gtk" ];
        "org.freedesktop.impl.portal.Screenshot" = [ "gnome" ];
        "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
      };
    };
  };

  # --- Security & Audio ---
  security.rtkit.enable = true;
  security.polkit.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # --- Bluetooth & File Management ---
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };
  services.blueman.enable = true;

  services.gvfs.enable = true;
  services.udisks2.enable = true;
  services.tumbler.enable = true;

  # --- Networking & Firewall ---
  networking = {
    hostName = "IuseNixOSbtw";
    networkmanager.enable = true;
    firewall.enable = true;
  };

  # --- Timezone & Localization ---
  time.timeZone = "Europe/Kyiv";

  i18n.defaultLocale = "ru_UA.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "uk_UA.UTF-8";
    LC_IDENTIFICATION = "uk_UA.UTF-8";
    LC_MEASUREMENT = "uk_UA.UTF-8";
    LC_MONETARY = "uk_UA.UTF-8";
    LC_NAME = "uk_UA.UTF-8";
    LC_NUMERIC = "uk_UA.UTF-8";
    LC_PAPER = "uk_UA.UTF-8";
    LC_TELEPHONE = "uk_UA.UTF-8";
    LC_TIME = "uk_UA.UTF-8";
  };

  # --- Keyboard ---
  services.xserver.xkb = {
    layout = "us,ua,ru";
    variant = "";
    options = "grp:alt_shift_toggle";
  };
  console.keyMap = "ua-utf";

  # --- Shell & Prompt ---
  programs.fish.enable = true;

  # --- User ---
  users.users.mbkchel = {
    isNormalUser = true;
    description = "mbkchel";
    shell = pkgs.fish;
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

 
  # --- Packages ---
  environment.systemPackages = (with pkgs; [
    foot
    noctalia
    rofi
    firefox
    thunar
    kdePackages.kate
    kdePackages.dolphin

    neovim
    git
    starship
    zoxide
    rustup
    obsidian
    gcc
    clang
    haruna 
    python3
    pkg-config 
    alsa-lib   

    discord
    steam
    telegram-desktop

    wget
    curl
  ]) ++ lib.optional (builtins.pathExists /home/mbkchel/SysPrint/nix/package.nix)
    (pkgs.callPackage /home/mbkchel/SysPrint/nix/package.nix {}); 

  # --- Fonts ---
  fonts.packages = with pkgs; [
    iosevka
    nerd-fonts.jetbrains-mono
    noto-fonts
    noto-fonts-color-emoji
  ];

  fonts.fontconfig = {
    enable = true;
    antialias = true;
    hinting.enable = true;
  };

  # --- Nix & Flatpak ---
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  services.flatpak.enable = true;
  nixpkgs.config.allowUnfree = true;

  # --- State Version ---
  system.stateVersion = "26.11";
}

