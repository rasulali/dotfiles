{ config, lib, pkgs, inputs, utils, autoCpuFreqGnomePackage, ... }:

let
  disableAudioLeds = false;
in
{
  imports = [
    ./hardware-configuration.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.timeout = 0;
  boot.initrd.luks.devices."cryptroot".allowDiscards = true;
  boot.initrd.luks.devices."cryptroot".bypassWorkqueues = true;
  fileSystems."/".options = [ "subvolid=256" "compress=zstd:1" "noatime" "discard=async" "space_cache=v2" ];
  fileSystems."/home".options = [ "subvolid=257" "compress=zstd:1" "noatime" "discard=async" "space_cache=v2" ];
  fileSystems."/nix".options = [ "subvolid=258" "compress=zstd:1" "noatime" "discard=async" "space_cache=v2" ];
  fileSystems."/var/log".options = [ "subvolid=259" "compress=zstd:1" "noatime" "discard=async" "space_cache=v2" ];
  fileSystems."/var/cache".options = [ "subvolid=260" "compress=zstd:1" "noatime" "discard=async" "space_cache=v2" ];
  fileSystems."/swap".options = [ "subvolid=261" "noatime" "discard=async" "space_cache=v2" ];
  fileSystems."/var/lib/libvirt".options = [ "subvolid=262" "compress=zstd:1" "noatime" "discard=async" "space_cache=v2" ];
  swapDevices = [{ device = "/swap/swapfile"; }];
  networking.hostName = "Polaris";
  boot.tmp.useTmpfs = true;
  time.timeZone = "Asia/Baku";
  users.users.rasul = {
    description = "Rəsul Əliyev";
    isNormalUser = true;
    shell = pkgs.zsh;
    extraGroups = [ "wheel" "networkmanager" "libvirtd" "docker" ];
  };

  programs.dconf.profiles.user.databases = [{
    locks = [ "/org/gnome/desktop/input-sources/xkb-options" ];
    settings = {
      "org/gnome/desktop/a11y/applications" = {
        screen-magnifier-enabled = true;
      };
      "org/gnome/desktop/a11y/magnifier" = {
        cross-hairs-length = lib.gvariant.mkInt32 58;
        mag-factor = 1.0;
        scroll-at-edges = false;
      };
      "org/gnome/desktop/calendar" = { show-weekdate = false; };
      "org/gnome/desktop/interface" = {
        color-scheme = "prefer-dark";
        enable-hot-corners = false;
        show-battery-percentage = true;
        toolkit-accessibility = true;
      };
      "org/gnome/desktop/input-sources" = {
        sources = lib.gvariant.mkArray [
          (lib.gvariant.mkTuple [ "xkb" "us" ])
          (lib.gvariant.mkTuple [ "xkb" "az" ])
          (lib.gvariant.mkTuple [ "xkb" "ru" ])
        ];
        xkb-options = [ "caps:escape_shifted_capslock" ];
      };
      "org/gnome/desktop/peripherals/mouse" = { accel-profile = "flat"; };
      "org/gnome/desktop/peripherals/pointingstick" = { accel-profile = "flat"; };
      "org/gnome/desktop/peripherals/touchpad" = { two-finger-scrolling-enabled = true; };
      "org/gnome/desktop/privacy" = {
        old-files-age = lib.gvariant.mkUint32 7;
        recent-files-max-age = lib.gvariant.mkInt32 (-1);
        remove-old-temp-files = true;
        remove-old-trash-files = true;
      };
      "org/gnome/desktop/session" = { idle-delay = lib.gvariant.mkUint32 900; };
      "org/gnome/desktop/wm/keybindings" = {
        activate-window-menu = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        begin-move = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        begin-resize = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        close = [ "<Super>w" ];
        cycle-group = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        cycle-group-backward = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        cycle-panels = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        cycle-panels-backward = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        cycle-windows = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        cycle-windows-backward = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        maximize = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        minimize = [ "<Super>i" ];
        move-to-monitor-down = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        move-to-monitor-left = [ "<Shift><Alt><Super>Left" ];
        move-to-monitor-right = [ "<Shift><Alt><Super>Right" ];
        move-to-monitor-up = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        move-to-workspace-1 = [ "<Super><Shift>1" ];
        move-to-workspace-2 = [ "<Super><Shift>2" ];
        move-to-workspace-3 = [ "<Super><Shift>3" ];
        move-to-workspace-4 = [ "<Super><Shift>4" ];
        move-to-workspace-5 = [ "<Super><Shift>5" ];
        move-to-workspace-6 = [ "<Super><Shift>6" ];
        move-to-workspace-7 = [ "<Super><Shift>7" ];
        move-to-workspace-8 = [ "<Super><Shift>8" ];
        move-to-workspace-9 = [ "<Super><Shift>9" ];
        move-to-workspace-10 = [ "<Super><Shift>0" ];
        move-to-workspace-last = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        move-to-workspace-left = [ "<Shift><Super>Left" ];
        move-to-workspace-right = [ "<Shift><Super>Right" ];
        panel-run-dialog = [ "<Super>r" ];
        switch-applications = [ "<Super>Tab" ];
        switch-applications-backward = [ "<Shift><Super>Tab" ];
        switch-panels = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        switch-panels-backward = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        switch-input-source = [ "<Alt>space" ];
        switch-input-source-backward = [ "<Shift><Alt>space" ];
        switch-to-workspace-1 = [ "<Super>1" ];
        switch-to-workspace-2 = [ "<Super>2" ];
        switch-to-workspace-3 = [ "<Super>3" ];
        switch-to-workspace-4 = [ "<Super>4" ];
        switch-to-workspace-5 = [ "<Super>5" ];
        switch-to-workspace-6 = [ "<Super>6" ];
        switch-to-workspace-7 = [ "<Super>7" ];
        switch-to-workspace-8 = [ "<Super>8" ];
        switch-to-workspace-9 = [ "<Super>9" ];
        switch-to-workspace-10 = [ "<Super>0" ];
        switch-to-workspace-last = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        switch-to-workspace-left = [ "<Super>Left" ];
        switch-to-workspace-right = [ "<Super>Right" ];
        switch-windows = [ "<Alt>Tab" ];
        switch-windows-backward = [ "<Shift><Alt>Tab" ];
        toggle-maximized = [ "<Super>o" ];
      };
      "org/gnome/mutter" = {
        overlay-key = "";
        workspaces-only-on-primary = false;
      };
      "org/gnome/mutter/keybindings" = {
        toggle-tiled-left = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        toggle-tiled-right = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
      };
      "org/gnome/mutter/wayland/keybindings" = {
        restore-shortcuts = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
      };
      "org/gnome/settings-daemon/plugins/color" = {
        night-light-enabled = false;
        night-light-schedule-automatic = false;
      };
      "org/gnome/settings-daemon/plugins/media-keys" = {
        custom-keybindings = [
          "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/"
        ];
        home = [ "<Super>e" ];
        logout = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        magnifier = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        magnifier-zoom-in = [ "<Shift><Super>equal" ];
        magnifier-zoom-out = [ "<Shift><Super>minus" ];
        search = [ "<Super>space" ];
        screenreader = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        www = [ "<Super>f" ];
      };
      "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0" = {
        binding = "<Super>Return";
        command = "ghostty";
        name = "Terminal";
      };
      "org/gnome/settings-daemon/plugins/power" = {
        sleep-inactive-ac-type = "nothing";
        sleep-inactive-battery-timeout = lib.gvariant.mkUint32 1800;
      };
      "org/gnome/shell" = {
        always-show-log-out = true;
      } // lib.optionalAttrs config.programs.auto-cpufreq-gnome.enable {
        enabled-extensions = [ autoCpuFreqGnomePackage.uuid ];
      };
      "org/gnome/shell/keybindings" = {
        focus-active-notification = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        screenshot = [ "<Super>s" ];
        screenshot-window = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        show-screen-recording-ui = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        show-screenshot-ui = [ "<Shift><Super>s" ];
        switch-to-application-1 = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        switch-to-application-2 = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        switch-to-application-3 = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        switch-to-application-4 = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        switch-to-application-5 = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        switch-to-application-6 = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        switch-to-application-7 = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        switch-to-application-8 = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        switch-to-application-9 = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        toggle-message-tray = [ "<Alt>v" ];
        toggle-application-view = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
        toggle-quick-settings = lib.gvariant.mkEmptyArray lib.gvariant.type.string;
      };
    };
  }];

  virtualisation.libvirtd = {
    enable = true;
    qemu.swtpm.enable = true;
  };
  virtualisation.spiceUSBRedirection.enable = true;
  programs.virt-manager.enable = true;

  virtualisation.docker = {
    enable = true;
    daemon.settings = {
      "log-driver" = "local";
      "log-opts" = {
        "max-size" = "20m";
        "max-file" = "5";
      };
    };
  };
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nixpkgs.config.android_sdk.accept_license = true;
  nixpkgs.config.allowUnfreePredicate = pkg:
    (pkg.meta.homepage or null) == "https://developer.android.com/tools"
    || lib.getName pkg == "lmstudio";
  programs.java.enable = true;
  environment.variables.ANDROID_HOME = "${pkgs.androidenv.androidPkgs.androidsdk}/libexec/android-sdk";
  environment.variables.GOPATH = "$HOME/.local/share/go";
  environment.variables.GOMODCACHE = "$HOME/.cache/go/mod";
  environment.variables.GOBIN = "$HOME/.local/bin";
  console.useXkbConfig = true;
  services.xserver.xkb.options = "caps:escape_shifted_capslock";
  boot.kernelPackages = pkgs.linuxPackages_latest;
  systemd.services.thinkpad-mic-led = lib.mkIf (!disableAudioLeds) (let
    hda = "/dev/snd/by-path/pci-0000:07:00.6";
    acp = "/dev/snd/by-path/pci-0000:07:00.5-platform-acp_pdm_mach.0";
    devices = map (path: "${utils.escapeSystemdPath path}.device") [ hda acp ];
  in {
    description = "Initialize the ThinkPad digital microphone mute indicator";
    wantedBy = [ "multi-user.target" ];
    requires = devices;
    after = devices;
    before = [ "display-manager.service" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = ''${pkgs.alsa-utils}/bin/alsaucm -c hw:${hda} set _fboot ""'';
    };
  });
  services.udev.extraRules = lib.mkIf disableAudioLeds ''
    ACTION=="add", SUBSYSTEM=="leds", KERNEL=="platform::mute|platform::micmute", ATTR{trigger}="none", ATTR{brightness}="0"
  '';
  networking.networkmanager.enable = true;
  services.tailscale.enable = true;
  services.postgresql.enable = true;

  services.fprintd.enable = true;
  security.pam.services.polkit-1.fprintAuth = true;
  services.auto-cpufreq.enable = true;
  services.power-profiles-daemon.enable = lib.mkForce false;
  programs.auto-cpufreq-gnome.enable = true;
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;
  services.gnome.gnome-keyring.enable = true;
  programs.seahorse.enable = true;
  services.gnome.core-apps.enable = false;
  services.gnome.core-developer-tools.enable = false;
  services.gnome.games.enable = false;
  environment.gnome.excludePackages = with pkgs; [ gnome-tour gnome-user-docs ];

  xdg.portal.enable = true;
  services.flatpak.enable = true;
  environment.etc."flatpak/overrides/com.getmailspring.Mailspring".text = ''
    [Session Bus Policy]
    org.freedesktop.secrets=talk
  '';
  systemd.tmpfiles.rules = [
    "d /var/lib/flatpak/overrides 0755 root root -"
    "L+ /var/lib/flatpak/overrides/com.getmailspring.Mailspring - - - - /etc/flatpak/overrides/com.getmailspring.Mailspring"
  ];
  systemd.services.flatpak-repo = {
    description = "Add the Flathub Flatpak remote";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    path = [ pkgs.flatpak ];
    script = ''
      flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    '';
  };

  programs.appimage = {
    enable = true;
    binfmt = true;
  };
  programs.firefox.enable = true;
  programs.zsh.enable = true;
  i18n.supportedLocales = [ "en_US.UTF-8/UTF-8" "en_GB.UTF-8/UTF-8" ];

  environment.systemPackages = (with pkgs; [
    neovim
    lazygit
    git
    gh
    oci-cli
    ripgrep
    curl
    wget
    jq
    nodejs
    bun
    pnpm
    go
    golangci-lint
    python3
    uv
    ruff
    android-tools
    androidenv.androidPkgs.androidsdk
    fzf
    fd
    wl-clipboard
    eza
    zip
    unzip
    ffmpeg
    btrfs-progs
    docker-compose
    ollama
    lmstudio
    llama-cpp-vulkan
    vllm
    chromium
    fragments
    gnome-tweaks
    power-profiles-daemon
    gnome-calculator
    gnome-calendar
    snapshot
    gnome-clocks
    gnome-disk-utility
    nautilus
    gnome-weather
    apostrophe
    leaf-markdown-viewer
    bitwarden-desktop
    tmux
    stow
    zsh
    ghostty
    libreoffice-qt
    hunspell
    hunspellDicts.en_US
    hunspellDicts.ru_RU
    (stdenvNoCC.mkDerivation {
      pname = "hunspell-dict-az_AZ-mozillaz";
      version = "2024-04-25";
      src = fetchFromGitHub {
        owner = "mozillaz";
        repo = "spellchecker";
        rev = "7f484fc96126919ccdb1f65908558b36a5b43301";
        hash = "sha256-FTtuKePpJ4OXuF0dws/dvK89qWDSYWRkz4HllYS0DnI=";
      };
      dontBuild = true;
      installPhase = ''
        install -Dm644 dictionaries/az.aff "$out/share/hunspell/az_AZ.aff"
        install -Dm644 dictionaries/az.dic "$out/share/hunspell/az_AZ.dic"
        install -d "$out/share/myspell/dicts"
        ln -s "$out/share/hunspell/az_AZ.aff" "$out/share/myspell/dicts/az_AZ.aff"
        ln -s "$out/share/hunspell/az_AZ.dic" "$out/share/myspell/dicts/az_AZ.dic"
      '';
      meta = {
        description = "Azerbaijani Hunspell dictionary";
        homepage = "https://github.com/mozillaz/spellchecker";
        license = lib.licenses.mpl20;
        platforms = lib.platforms.all;
      };
    })
    inputs.zen-browser.packages."${pkgs.stdenv.hostPlatform.system}".default
    inputs.codex-nix.packages."${pkgs.stdenv.hostPlatform.system}".default
    inputs.antigravity-nix.packages."${pkgs.stdenv.hostPlatform.system}".google-antigravity-cli
    inputs.nix-claude-code.packages."${pkgs.stdenv.hostPlatform.system}".latest
    (inputs.opencode.packages."${pkgs.stdenv.hostPlatform.system}".default.override {
      node_modules = inputs.opencode.packages."${pkgs.stdenv.hostPlatform.system}".node_modules_updater.override {
        hash = "sha256-RXrwbOwbYAHuofiv5pgvXCmXlbNhOCrvLmDOT8FjiNs=";
      };
    })
  ]) ++ lib.optionals config.programs.auto-cpufreq-gnome.enable [ autoCpuFreqGnomePackage ];

  system.stateVersion = "26.11";
}
