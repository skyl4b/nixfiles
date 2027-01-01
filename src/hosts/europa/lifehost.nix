{ config, pkgs, ... }:

{
  imports = [ ../../modules/nixos/virtualisation/podman.nix ];

  fileSystems."/mnt/data" = {
    device = "/dev/disk/by-uuid/1ae2215c-703f-4ab1-bd00-3a263a2ced8f";
    fsType = "xfs";
    options = [ "nodev" "nosuid" ];
  };
  boot.supportedFilesystems = [ "xfs" ];

  # Match the original rootless container ownership on the XFS volume.
  users.groups.skylab.gid = 1001;
  users.users.skylab = {
    group = "skylab";
    subUidRanges = [{ startUid = 165536; count = 65536; }];
    subGidRanges = [{ startGid = 165536; count = 65536; }];
    linger = true;
  };

  virtualisation.containers.storage.settings.storage.rootless_storage_path =
    "/mnt/data/podman-storage-nixos/$USER";

  # Lifehost's unprivileged containers publish DNS and HTTP(S) ports.
  boot.kernel.sysctl."net.ipv4.ip_unprivileged_port_start" = 53;
  networking.firewall = {
    allowedTCPPorts = [ 80 ];
    allowedUDPPorts = [ 443 ];
    interfaces.tailscale0 = {
      allowedTCPPorts = [ 53 443 ];
      allowedUDPPorts = [ 53 ];
    };
  };

  systemd.services.tailscaled.environment.TS_PERMIT_CERT_UID = toString config.users.users.skylab.uid;

  # The restored Lifehost checkout probes the conventional Quadlet path.
  systemd.tmpfiles.rules = [
    "L /usr/libexec/podman/quadlet - - - - ${config.virtualisation.podman.package}/lib/systemd/system-generators/podman-system-generator"
  ];

  environment.systemPackages = with pkgs; [ curl openssl python3 ];
}
