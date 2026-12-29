# Europa

Europa is an Oracle Cloud Ampere A1 Flex VPS with an ARM64 CPU and UEFI
firmware. The live instance currently runs Rocky Linux. It has a 50 GB boot
volume and a separate 150 GB XFS data volume.

The flake defines a headless NixOS system for `aarch64-linux`. It uses
systemd-networkd with DHCP, a serial console on `ttyAMA0`, and systemd-boot
with the UEFI fallback path. The `skylab` account uses UID 1001, the shared
Skylab public key, and a password for `sudo`. SSH permits public-key login
for the admin account and denies root and password login.

Tailscale starts at boot. After installation, run `just tailscale-up` to enroll
the instance. See [Tailscale setup](../maintenance.md#tailscale).

## Boot volume layout

[Europa's Disko configuration](../../src/hosts/europa/disk-config.nix) targets
the 50 GB OCI boot volume by its WWN. It creates a GPT with a 1 GiB FAT EFI
partition labeled `ESP` at `/boot` and an ext4 partition labeled `nixos` at `/`.
The separate 150 GB XFS data volume is outside the Disko layout.

`just disko europa` erases the configured boot volume. Before running it,
verify the WWN in the installer against the OCI boot attachment, test the OCI
serial console, and confirm how to boot the Rocky backup if recovery is needed.

## Provision the sudo password before installation

Agenix decrypts Europa's password hash before NixOS creates the `skylab`
account. Use a dedicated decryption identity and password for Europa. Keep the
identity and encrypted hash in a private backup so they can be restored if the
boot volume is replaced.

On a trusted machine with `ssh-keygen`, `age`, and `mkpasswd` (from `whois`),
create the identity and encrypt a password hash. `mkpasswd` prompts for the
password and sends only the hash to `age`.

```bash
europa_credentials=$(mktemp -d "$HOME/europa-credentials.XXXXXX")
ssh-keygen -t ed25519 -N '' -f "$europa_credentials/identity"
(
  set -euo pipefail
  mkpasswd --method=yescrypt | age --encrypt -R "$europa_credentials/identity.pub" \
    --output "$europa_credentials/skylab-password.age"
  age --decrypt -i "$europa_credentials/identity" \
    "$europa_credentials/skylab-password.age" >/dev/null
)
```

From the installer checkout, with Europa's target root mounted at `/mnt` and
the credential files available at the absolute path in `europa_credentials`,
provision both files before running `nixos-install`.

```bash
just provision-identity "$europa_credentials/identity" /mnt
sudo install -o root -g root -m 0600 "$europa_credentials/skylab-password.age" \
  /mnt/var/lib/agenix/skylab-password.age
```

To rotate the password, encrypt a new hash to the same identity's public key,
replace the encrypted file, and activate the configuration again.

## Build and validation

Use an ARM64 builder or configure ARM64 emulation on the build machine.

```sh
just check-host europa
just plan europa
just build europa
```

The initial validation built the ARM64 closure from the pinned flake and booted
it under QEMU with UEFI firmware and a disposable virtio SCSI disk. It verified
the `nixos` and `ESP` mounts, DHCP, the serial login prompt, the firewall, and
`sudo` over SSH. SSH was forwarded to localhost and used a temporary VM key.
The guest rejected root SSH login. It installed its own systemd-boot entry and
booted from that entry after the temporary first-boot entry was removed. SSH
and the firewall were active after the reboot.

A fresh VM boot with a provisioned agenix identity and encrypted yescrypt hash
verified that `sudo` rejected an absent or incorrect password and accepted the
provisioned password. SSH still accepted the test key, and the running daemon's
password and keyboard-interactive authentication were disabled.

### Full Disko install rehearsal

An ARM64 UEFI rescue VM ran the pinned Disko script with the boot device set to
the VM's VirtIO disk ID. Disko replaced the test boot disk's old GPT and mounted
the new filesystems at `/mnt` and `/mnt/boot`. A separate writable XFS disk was
attached throughout the rehearsal. Its checksum matched before formatting,
after installation, and after the final shutdown.

The rehearsal provisioned a temporary agenix identity and encrypted password
hash, then used `nixos-install --system` to install the prebuilt Europa closure.
With the rescue disk removed and fresh UEFI variables, the VM booted from the
installed fallback loader. Key-based SSH, password-required `sudo`, and the
Tailscale service worked on first boot and after a second reboot. The rehearsal
started from a local rescue disk. The OCI `kexec` transition and recovery access
are deployment checks.
