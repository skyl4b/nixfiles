{
  description = "Skylab's nix config files";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "github:nixos/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Keep upstream's nixpkgs pin so its release binary cache can be used.
    proton-drive-linux.url = "github:narrrl/proton-drive-linux/v3.6.0";
  };

  outputs = inputs@{ ... }:
    let
      mkHost = import ./src/lib/mk-host.nix { inherit inputs; };
      mkUser = import ./src/lib/mk-user.nix;
      skylabAuthorizedKeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAknKoOCh4U3ZQK839e+i29Ae79hTbhoGlqPrmAjDBwd"
      ];
      skylab = { config, lib, ... }: mkUser {
        name = "skylab";
        profile = "complete";
        description = "Eduardo Farinati Leite";
        homeStateVersion = "23.11";
        homeModules = [
          ./src/modules/home/doom.nix
          ./src/modules/home/keyboard.nix
          ./src/modules/home/proton.nix
          ./src/modules/home/zsh.nix
        ];
        authorizedKeys = skylabAuthorizedKeys;
        extraGroups = [ "wheel" "networkmanager" "adm" ]
          ++ lib.optional config.virtualisation.docker.enable "docker"
          ++ lib.optionals config.virtualisation.libvirtd.enable [ "kvm" "libvirtd" ]
          ++ [ "video" ];
      };
    in
    {
      devShells = inputs.nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (system:
        let
          pkgs = inputs.nixpkgs.legacyPackages.${system};
          pythonWithTestLibraries = pkgs.python3.withPackages (ps: [ ps.pexpect ps.pyte ]);
        in
        {
          default = pkgs.mkShellNoCC {
            packages = with pkgs; [
              bashInteractive
              chezmoi
              coreutils
              git
              jq
              just
              lua
              pythonWithTestLibraries
              shellcheck
              tmux
            ];
          };
        });

      nixosConfigurations = {
        europa = mkHost {
          hostName = "europa";
          system = "aarch64-linux";
          users = [
            {
              users.users.skylab = {
                isNormalUser = true;
                uid = 1001;
                extraGroups = [ "wheel" ];
                openssh.authorizedKeys.keys = skylabAuthorizedKeys;
              };
            }
          ];
        };
        jupiter = mkHost {
          hostName = "jupiter";
          users = [ skylab ];
          hardwareModules = with inputs.nixos-hardware.nixosModules; [
            common-cpu-intel
            common-gpu-nvidia
            common-pc-laptop-ssd
            system76
          ];
        };
        mars = mkHost {
          hostName = "mars";
          users = [ skylab ];
          hardwareModules = with inputs.nixos-hardware.nixosModules; [
            common-cpu-amd
            common-gpu-nvidia
            common-pc-laptop-ssd
          ];
        };
        moon = mkHost {
          hostName = "moon";
          users = [ skylab ];
          hardwareModules = with inputs.nixos-hardware.nixosModules; [
            common-cpu-intel-cpu-only
            common-pc-laptop
          ];
        };
      };
    };
}
