{ config, pkgs, lib, inputs,... }:

let
  gpuProfile = "nvidia"; # "amd" | "nvidia" | "intel"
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
  boot.tmp.cleanOnBoot = true;
  boot.supportedFilesystems = [ "ntfs" ];
  boot.kernelPackages = pkgs.linuxPackages_latest;

  zramSwap = {
  enable = true;
  memoryPercent = 15;
};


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
    package = config.boot.kernelPackages.nvidiaPackages.latest;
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
  ];

  environment.sessionVariables.NIXOS_OZONE_WL = "1";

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
  programs.umbriel.enable = true;

  services.xserver.enable = true;

services.displayManager.sddm = {
  enable = true;
  wayland.enable = false;
  settings.Theme = {
    CursorTheme = "Adwaita";
    CursorSize = 24;
  };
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
      common.default = [ "gtk" ];
      niri = {
        default = [ "gnome" "gtk" ];
        "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
        "org.freedesktop.impl.portal.Screenshot" = [ "gnome" ];
        "org.freedesktop.impl.portal.ScreenCast" = [ "gnome" ];
      };
    };
  };

  programs.obs-studio = {
    enable = true;
    package = pkgs.obs-studio.override {
      cudaSupport = true;
    };
    plugins = with pkgs.obs-studio-plugins; [
      obs-pipewire-audio-capture 
      obs-vkcapture
      wlrobs
      ];
  };


  environment.etc."xdg/menus/applications.menu".source =
    "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";

  # --- Security & Audio ---
  security.rtkit.enable = true;
  security.polkit.enable = true;

  # Polkit authentication agent for niri (password dialogs)
  systemd.user.services.polkit-kde-authentication-agent-1 = {
    description = "Polkit authentication agent";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.kdePackages.polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1";
      Restart = "on-failure";
    };
  };

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # --- Bluetooth, Drives & Power ---
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };
  services.blueman.enable = true;

  services.gvfs.enable = true;
  services.udisks2.enable = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;
  services.fwupd.enable = true;

  # Auto Mount USB flash
  systemd.user.services.udiskie = {
    description = "Automount removable drives";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.udiskie}/bin/udiskie --smart-tray";
      Restart = "on-failure";
    };
  };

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

  # --- Shell ---
  programs.fish.enable = true;

  # --- User ---
  users.users.mbkchel = {
    isNormalUser = true;
    description = "mbkchel";
    shell = pkgs.fish;
    extraGroups = [ "networkmanager" "wheel" ];
  };

  # --- Games ---
  programs.steam.enable = true;
  programs.gamemode.enable = true;

  # --- OpenRGB ---
  services.hardware.openrgb.enable = true;

  # --- Packages ---
  environment.systemPackages = (with pkgs; [
    # desktop
    foot
    adwaita-icon-theme
    noctalia
    rofi
    firefox
    xwayland-satellite
    udiskie

    # Dolphin
    kdePackages.dolphin
    kdePackages.kio-extras
    kdePackages.kio-fuse
    kdePackages.qtsvg
    kdePackages.ark
    kdePackages.kdegraphics-thumbnailers
    kdePackages.ffmpegthumbs
    kdePackages.kate
    kdePackages.polkit-kde-agent-1

    # dev
    neovim
    zig
    rust-rover
    hyperfine
    git
    starship
    zoxide
    rustup
    gcc
    clang
    python3

    # apps
    obsidian
    inputs.zen-browser.packages."${pkgs.stdenv.hostPlatform.system}".default
    fastfetch
    opencode
    haruna
    cowsay
    discord
    telegram-desktop
    kdePackages.kdenlive
    spotify
    nvibrant

    wget
    curl
    wl-clipboard
  ]) ++ lib.optional (builtins.pathExists /home/mbkchel/SysPrint/nix/package.nix)
    (pkgs.callPackage /home/mbkchel/SysPrint/nix/package.nix {});

  # --- Fonts ---
  fonts.packages = with pkgs; [
    nerd-fonts.iosevka
    nerd-fonts.jetbrains-mono
    noto-fonts
    noto-fonts-color-emoji
  ];

  fonts.fontconfig = {
    enable = true;
    antialias = true;
    hinting.enable = true;
    defaultFonts = {
      monospace = [ "Iosevka Nerd Font Mono" ];
      emoji = [ "Noto Color Emoji" ];
    };
  };

  # --- Nix & Flatpak ---
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  nix.optimise = {
    automatic = true;
    dates = "weekly";
  };

  services.flatpak.enable = true;
  nixpkgs.config.allowUnfree = true;

  # --- State Version ---
  system.stateVersion = "26.11";
}
