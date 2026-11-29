{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-vllm.url = "github:NixOS/nixpkgs/nixos-26.11";
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    codex-nix.url = "github:SecBear/codex-nix";
    antigravity-nix.url = "github:jacopone/antigravity-nix/v2.35.2-4585983447007232";
    nix-claude-code.url = "github:ryoppippi/nix-claude-code";
    opencode.url = "github:anomalyco/opencode/v2.4.2";
  };
  outputs = { nixpkgs, ... }@inputs:
  let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
    extensionSrc = pkgs.fetchFromGitHub {
      owner = "rasulali";
      repo = "auto-cpufreq-gnome";
      rev = "ed95259bc0dead76ec21ac836e66304115cfb979";
      hash = "sha256-gq6eGmheo1iqkF9DNkTooUPYHiBmbKX95Rx6eEP+dJA=";
    };
    extensionMetadata = builtins.fromJSON (builtins.readFile "${extensionSrc}/metadata.json");
    autoCpuFreqGnome = pkgs.stdenvNoCC.mkDerivation {
      pname = "auto-cpufreq-gnome-extension";
      version = toString extensionMetadata.version;
      src = extensionSrc;
      dontUnpack = true;
      dontBuild = true;

      installPhase = ''
        extensionDir="$out/share/gnome-shell/extensions/${extensionMetadata.uuid}"
        mkdir -p "$extensionDir"
        cp -R "$src"/. "$extensionDir"/
      '';

      passthru = {
        uuid = extensionMetadata.uuid;
        shellVersions = extensionMetadata."shell-version";
      };

      meta = {
        description = "GNOME Shell controls for auto-cpufreq";
        homepage = "https://github.com/rasulali/auto-cpufreq-gnome";
        platforms = pkgs.lib.platforms.linux;
      };
    };
  in {
    packages.${system}.auto-cpufreq-gnome = autoCpuFreqGnome;

    nixosConfigurations.Polaris = nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = {
        inherit inputs;
        autoCpuFreqGnomePackage = autoCpuFreqGnome;
      };
      modules = [
        ./configuration.nix
        ({ config, lib, pkgs, autoCpuFreqGnomePackage, ... }: {
          options.programs.auto-cpufreq-gnome.enable = lib.mkEnableOption "the Auto-cpufreq GNOME Shell extension";

          config.assertions = [
            {
              assertion =
                !config.programs.auto-cpufreq-gnome.enable
                || builtins.elem (lib.versions.major pkgs.gnome-shell.version) autoCpuFreqGnomePackage.shellVersions;
              message = "The Auto-cpufreq GNOME extension does not declare support for this GNOME Shell version.";
            }
          ];
        })
      ];
    };
  };
}
