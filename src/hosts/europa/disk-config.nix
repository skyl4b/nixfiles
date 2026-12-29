{ ... }:

{
  disko.devices.disk.europa = {
    type = "disk";
    # OCI's 50 GB boot volume.
    device = "/dev/disk/by-id/wwn-0x60acb95c23984cdf95442f6328427abd";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "1G";
          type = "EF00";
          label = "europa-esp";
          content = {
            type = "filesystem";
            format = "vfat";
            extraArgs = [ "-n" "ESP" ];
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        root = {
          size = "100%";
          label = "europa-root";
          content = {
            type = "filesystem";
            format = "ext4";
            extraArgs = [ "-L" "nixos" ];
            mountpoint = "/";
          };
        };
      };
    };
  };
}
