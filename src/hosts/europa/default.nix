{ config, inputs, modulesPath, pkgs, ... }:

{
  imports = [
    inputs.agenix.nixosModules.default
    (modulesPath + "/profiles/qemu-guest.nix")
    ../../modules/nixos/nix.nix
  ];

  age = {
    identityPaths = [ "/var/lib/agenix/identity" ];
    # Provision Europa's encrypted password hash on the target before activation.
    secrets.skylab-password.file = "/var/lib/agenix/skylab-password.age";
  };

  boot = {
    kernelParams = [ "console=ttyAMA0,115200" ];
    loader = {
      efi.canTouchEfiVariables = false;
      systemd-boot = {
        enable = true;
        configurationLimit = 5;
      };
    };
  };

  # Filesystem labels for a new NixOS boot disk. The data volume is separate.
  fileSystems = {
    "/" = {
      device = "/dev/disk/by-label/nixos";
      fsType = "ext4";
    };
    "/boot" = {
      device = "/dev/disk/by-label/ESP";
      fsType = "vfat";
      options = [ "umask=0077" ];
    };
  };

  networking = {
    useNetworkd = true;
    useDHCP = true;
    firewall.enable = true;
  };

  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PubkeyAuthentication = true;
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  users.mutableUsers = false;
  users.users.skylab.hashedPasswordFile = config.age.secrets.skylab-password.path;
  security.sudo.wheelNeedsPassword = true;

  environment.systemPackages = with pkgs; [ git jq just ];

  system.stateVersion = "26.11";
}
