# Setup and maintenance

This is the current operating guide. The [modernization plan](modernization/plan.md)
and its linked reports record how the repository reached this state.

Jupiter and Mars are reference NixOS configurations with integrated Home Manager.
[Moon, a Surface Go 3](hosts/moon.md), is the first installed device. It uses
GNOME and the complete user profile on an
8 GB RAM, 119.2 GiB NVMe, Wi-Fi-only device. The installation replaced Aurora
without disk encryption. Disko defines a 1 GiB EFI partition and ext4 root on
the drive's observed stable device identifier, using `nixos` and `efi`
labels for the new layout. Recheck the disk from the installer before applying
that layout. The supplied inventory confirms UEFI and Secure Boot disabled.
The user reported a successful installation on 2026-10-29, including working
camera, pen, rotation, and folio keyboard. Moon's generated hardware module is
now included and imported directly. The [device installation guide](install.md)
covers local TTY setup, optional SSH, confirmed Disko execution, and copying the
checkout into the installed user's home.

All hosts install `just` and `jq` system-wide for managing the configuration.
On an older installation missing either tool, pull the latest changes and use
this one-time bootstrap from the checkout on Moon:

```sh
git pull
nix shell --no-update-lock-file \
  .#nixosConfigurations.moon.pkgs.just \
  .#nixosConfigurations.moon.pkgs.jq -c just switch
```

After rebuilding, `just switch` works directly. For another host, replace
`moon` in both package references with its configured hostname.

## Work on the repository

Run from the checkout with the `nix-command` and `flakes` features enabled.

```sh
nix develop -c just check
nix develop -c just hosts
nix develop -c just check-host jupiter
nix develop -c just plan jupiter
```

The development shell uses the nixpkgs pin in `flake.lock`. Run `nix develop`
to enter it interactively and use the root justfile. If your Nix installation
requires enabling flakes for each invocation, start the shell with
`nix --extra-experimental-features 'nix-command flakes' develop`.

Host definitions and user declarations are under `src/hosts/` and `flake.nix`,
shared modules under `src/modules/`, shared home settings/package profiles under
`src/home/`, and native configuration under `src/dotfiles/`. `src/chezmoi/`
contains adapters pointing to those native files.

### Recipe organization

The root `justfile` defines shared settings, checkout/store variables, the chooser,
and explicit imports. Recipes live in two folders:

| Folder | Contents |
| --- | --- |
| `src/scripts/` | `nix.just`, `install.just`, `dotfiles.just`, `doom.just`, and `machine.just` for operational commands |
| `test/` | Feature-specific `.just` files, plus shared checks, baseline, portable rehearsal, and fixture support |

Imports preserve the flat command names: `just switch`, `just doom sync`,
`just check`, and `just test-doom` work as before. Recipe working directories
and `NIXFILES_CHECKOUT` resolve to the root checkout. Portable and Nix-backed tests
for the same feature share a file; Nix fixture modules remain under `src/tests/`.

Keep new automation in the relevant recipe file. Use `just check` to lint the
recipes and check formatting in **every** imported file; `just --fmt --check`
alone only checks the root file. Format an individual file with
`just --justfile <path>.just --fmt`.

Tests that make disposable checkouts use `just _copy-justfiles <destination>`.
This copies the root entry point and its imported recipe tree, so fixture commands
remain independent of the original checkout. Add only the native files and other
data needed by that test afterward.

### Doom Emacs

The personal Doom files are under `src/dotfiles/doom/`, linked for `skylab` by
Home Manager and available through portable chezmoi deployment. Nix provides
Emacs; `just doom-install` bootstraps the normal Doom checkout. Use
`just doom sync`, `just doom doctor`, and `just doom upgrade` for maintenance.
See the [Doom setup guide](doom-emacs.md) for deployment, existing-file handling,
and the separation between personal configuration and Doom's local state.

### Zsh

Skylab's personal Home Manager modules install and configure Zsh on every host.
Ghostty launches Zsh through `command = zsh` in its native configuration; the
account's login shell stays unchanged. After pulling the config change, reload
Ghostty's configuration or restart it, then open a new terminal session.

Home Manager owns the startup files: a small `~/.zshenv` loader points to
`~/.config/zsh/`, where the generated `.zshrc` loads the live personal preferences
from `src/dotfiles/zsh/config.zsh`. Edit that native file for interactive shell
preferences; a new Zsh session sees the edits without rebuilding.

The initial setup uses the existing Starship prompt, direnv, fzf's history/file/
directory widgets, and zoxide's `z`/`zi` commands. Nix supplies extra completions,
autosuggestions, and syntax highlighting. There is no separate plugin manager
or custom editing keymap. Zellij does not start automatically in Zsh.

History is shared across sessions, suppresses duplicates, and retains up to
50,000 entries in `~/.local/state/zsh/history`. Commands prefixed with a space
are omitted from saved history. Completion caches live in `~/.cache/zsh/`.
Home Manager's XDG settings determine these paths if customized.

Portable chezmoi deployment links only the native `zsh/config.zsh` preferences;
it leaves shell startup and plugin management to that system. Source
`"${XDG_CONFIG_HOME:-$HOME/.config}/zsh/config.zsh"` from an existing interactive
Zsh configuration to use those preferences there. Home Manager provides the
full setup on NixOS.

Run `just test-zsh-nix` for an isolated interactive startup check with the pinned
Zsh, plugins, and tool hooks. It also checks history/cache placement, live edits,
and quiet noninteractive startup without changing the real home configuration.

### Custom machine commands

Use the `my-` prefix for custom executables installed by this repository,
so they are easy to discover with shell completion. Install device-specific
utilities only on the relevant hosts. For example, Moon provides
`sudo my-reset-touchpad` for
[Type Cover touchpad recovery](hosts/moon.md#type-cover-touchpad-recovery).
Repository development and installation automation remains in Just recipes.

### Select a user package profile

Each host passes user modules to `mkHost`. `mkUser` defines both the account and
integrated Home Manager configuration directly from its arguments. The flake
defines `skylab = mkUser { ... };` once in its `let` block, then reuses it:

```nix
users = [ skylab ];
```

Choose `minimal` for daily tools, Neovim, Emacs, and all shared editor helpers.
Choose `complete` to add the specialized applications from the previous full
list. All three hosts currently share complete. Profiles select home
packages; desktop and system services are configured separately. See
[profile contents and constructor arguments](modernization/user-profiles.md).

### Desktop applications

Flatpak is enabled on every host, with Flathub preconfigured system-wide through
`/etc/flatpak/remotes.d/flathub.flatpakrepo`. GNOME Software can browse and install
its applications. The shared module pins Flathub's official repository descriptor,
including its signing key, using Flatpak's [native default remote configuration](https://docs.flatpak.org/en/latest/flatpak-command-reference.html#flatpakrepo).
After rebuilding, reopen GNOME Software; `flatpak remotes --system` lists the
available system repositories. Flatpak applications are managed separately from
Nix packages; use GNOME Software or `just update-flatpak` to update them.

The complete user profile supplies Anki (`anki`), PDF Arranger (`pdfarranger`),
and GitButler's desktop app (`gitbutler-tauri`) and CLI (`but`). Skylab uses this
profile on every host. Nix installs the CLI directly; the desktop app's
**Install CLI** action is unnecessary. Anki collections, application preferences,
and GitButler repository setup are managed locally in the applications.

Skylab's Home Manager configuration also installs the unofficial Proton Drive
mount/desktop client and official Proton Pass CLI on every host. The Drive
service starts automatically with Skylab's graphical session. Follow the
[Proton setup guide](proton.md) for the first cached build, sign-in, mounting,
login startup, and storage considerations.

Every host installs `pkgs.chatgpt`, the nixpkgs package for OpenAI's official
ChatGPT desktop app. Open it from the application menu or run `chatgpt`, then
sign in locally. The pinned package fetches OpenAI's Linux binary; updates follow
the repository's nixpkgs pin. OpenAI's [Linux documentation](https://learn.chatgpt.com/docs/linux/linux-app)
describes the app as a preview and does not list NixOS as a supported distribution.
The shared `NIXOS_OZONE_WL=1` preference makes nixpkgs launch it with native Wayland
in a Wayland session. OpenAI describes native Wayland support as experimental;
run `NIXOS_OZONE_WL= chatgpt` to use the app's upstream XWayland behavior instead.
Runtime behavior still needs testing on the target desktop.

Moon additionally installs [ZapZap](https://github.com/rafatosta/zapzap), an
unofficial WhatsApp Web client with its own window, desktop notifications, tray
integration, and spell-checking. Open ZapZap and link it from WhatsApp's
**Linked devices** screen on the phone. Its features follow WhatsApp Web; it
does not provide the native Windows/macOS WhatsApp application. Account sessions
stay local and are not managed by the repository.

### GNOME desktop defaults

Jupiter and Moon use O-Tiling for automatic window tiling, with AppIndicator,
Dash to Dock, Caffeine, and GSConnect enabled through unlocked system defaults. Users can
change their enabled extensions, and those choices survive rebuilds. The
declarations live in `src/modules/nixos/desktops/gnome.nix`; they apply only to
GNOME hosts.
The shared GNOME defaults also set `org.gnome.shell always-show-log-out` to
`true`, keeping Log Out visible. This is unlocked, so a user's explicit setting
still takes precedence.
O-Tiling uses its upstream settings and shortcuts; adjust them in its preferences
if needed. GNOME Console is retained as the standard desktop terminal; Ghostty
is supplied by the home modules with Cascadia Code NF and the shared
[terminal configuration](modernization/terminals.md). See the
[GNOME audit and cleanup](modernization/gnome-audit.md) for
the pinned extension version, package choices, and validation limits.

Every configuration importing the shared GNOME module gets
[GSConnect](https://github.com/GSConnect/gnome-shell-extension-gsconnect), GNOME's
implementation of KDE Connect. The NixOS KDE Connect module installs GSConnect
and opens TCP/UDP ports 1714–1764. After `just switch`, log out and back in.
If you have customized your enabled extensions, enable GSConnect in Extensions;
your existing choices take precedence over system defaults. Install KDE Connect
on the phone, connect both devices to the same local network, then request and
accept pairing in GSConnect's settings and the phone app. Pairing remains a
per-user action; see the [upstream connection guide](https://github.com/GSConnect/gnome-shell-extension-gsconnect/wiki/Help#connecting-an-android-device).

### Keyboard layout

Skylab's shared user declaration imports `src/modules/home/keyboard.nix`, setting
Colemak-DH (`us`, variant `colemak_dh`) in the user's GNOME input sources and
COSMIC keyboard configuration. The preference belongs to Skylab's Home Manager
configuration, independently of the minimal/complete package profile.

Home Manager reapplies the declared preference during activation. The GNOME
setting is writable, while COSMIC's keyboard file is managed by Home Manager.
System keyboard defaults remain US International for the graphical login screen
and `us-acentos` for the text console. Check the login layout when typing the
password; this change does not configure the installer keyboard either.

For local TTY layout and font changes, including persistent per-host console
settings, see [console setup](install.md#2-make-the-local-tty-comfortable).
These system-wide console settings are separate from the user's desktop layout.

Input Remapper is enabled on every host. Register each keyboard once with
`just remap-keyboard "Keyboard Name"` to copy the shared preset and
enable autoload for that device. The GUI configuration stays writable. See
[keyboard registration and remap behavior](input-remapper.md).

### Memory and local builds

Zram is an overridable shared workstation default (`zramSwap.enable =
lib.mkDefault true`), using the upstream compression/size defaults. Existing
disk swap remains configured on the reference hosts. Moon's one-job/two-core
Nix build limit is host-specific because of its CPU and 8 GB RAM.

### SSH access

All hosts enable OpenSSH by default and open TCP port 22 through the host
firewall. Skylab's shared user declaration authorizes the personal public key
ending in `eduardo@farinati.dev`. Connect as `skylab` using the matching private
key. SSH uses public-key authentication; password and keyboard-interactive
authentication and direct root login are disabled by default. Hosts can
override these shared defaults.

The `nixfiles-secrets` key is used for agenix decryption and is not authorized
for SSH login. These declarations take effect when the host configuration is
installed or activated.

### Tailscale

All hosts enable Tailscale by default, including its CLI and boot-time daemon.
The configured UDP transport port (41641 by default) is opened for direct peer
connections. After rebuilding a new device, authenticate once:

```sh
just tailscale-up
tailscale status
```

The recipe runs `sudo tailscale up`; follow its sign-in URL. Existing authenticated devices
retain their local Tailscale state across rebuilds. No auth key is stored in the
repository. The shared configuration uses ordinary peer connectivity; subnet
routing, exit-node settings, and Tailscale SSH can be selected separately when
needed. Ordinary OpenSSH remains configured as described above. See the
[Tailscale Linux setup](https://tailscale.com/docs/install/linux).

### Virtualization services

Each host imports the features it needs from
`src/modules/nixos/virtualisation/`. Jupiter uses Docker and libvirt/virt-manager;
Mars also uses Podman. Moon uses Docker, Podman, and Waydroid, without libvirt or
virt-manager. These system services are independent of the home package profile.
The shared user gains Docker and libvirt groups only when their services are
enabled. See [service choices and deployment tests](modernization/virtualisation.md).

### Run checks with a writable Nix store

Host recipes, the baseline, and the portable rehearsal use your configured
Nix store. Set `NIXFILES_STORE` to an absolute writable path to run their inner
Nix commands against a separate store. Tests that inspect an isolated store
use the ignored `.nixfiles/nix-test` directory by default. Set
`NIXFILES_TEST_ROOT` to change their scratch location.

```sh
nix develop -c env NIXFILES_STORE=/absolute/writable/scratch just baseline
nix develop -c env NIXFILES_TEST_ROOT=/absolute/writable/scratch just test-git-nix
```

The baseline checks the three workstation configurations and their build plans.
The portable rehearsal applies chezmoi into a temporary home and tests real
applications. Application builds may fetch pinned binaries. Running a relocated
store can require Linux user and mount namespaces.
See [store details](modernization/baseline.md#testing-from-a-non-nixos-system).

Use the focused `test-*-nix` tasks when changing an application's native files or
Home Manager integration. New Nix files must be tracked for Git-based flakes to
include them. Review and stage only the intended files.

## Portable setup when deployment resumes

Install the intended application binaries with the machine's package manager.
Chezmoi installs configuration and links.

Preview the destination before applying:

```sh
nix develop -c just dotfiles-diff /absolute/path/to/home
nix develop -c just dotfiles-apply /absolute/path/to/home
```

The source checkout is discovered automatically. These commands use
destination-specific chezmoi state under ignored `.nixfiles/chezmoi/`. For a
real home, review existing files and preserve the configuration before applying.

The adapters create live links. Editing `src/dotfiles/<app>/` changes what the
application reads immediately; some applications need a reload. Reapplying is
unnecessary for a content edit. After moving the checkout, run preview/apply
from the new location to refresh link destinations. Removing the checkout leaves
those links dangling.

Portable deployment intentionally omits Nix-only integration:

- Install and enable shell hooks for the chosen shell separately. Chezmoi does
  not replace shell startup files, aliases, or Home Manager shell integration.
- Ripgrep needs `RIPGREP_CONFIG_PATH` pointing to the deployed
  `${XDG_CONFIG_HOME:-$HOME/.config}/ripgrep/ripgreprc`; it does not discover that
  file automatically. Set the variable in the user's shell environment.
- Rebuild bat's theme cache with `bat cache --build` after installing/changing the
  theme files. Home Manager owns that activation hook on NixOS.
- Plain direnv works without the generated `direnv/lib/hm-nix-direnv.sh` loader.
  Nix-specific project environments need their own Nix/nix-direnv setup.
- tmux's base configuration works without plugins. Optional Catppuccin and
  resurrect installations use `tmux/plugins/catppuccin` and
  `tmux/plugins/resurrect` under the user's XDG config directory.
- Git's machine-local overrides belong in `git/config.local` beside the deployed
  config. This file is not managed by the adapters. GitHub credential integration
  expects `gh`, and the configured Git merge/diff tools expect Neovim.

The [portable validation report](modernization/portable-validation.md) states
what was tested and what still needs a fresh-machine trial.

## NixOS setup when deployment resumes

NixOS owns hardware and services. Integrated Home Manager owns user packages,
shell integration, and the deployed configuration in that home. Do not apply
chezmoi to the same files, and do not run standalone `home-manager switch`.

On the selected NixOS machine, create the live-file anchor before activation.
For the default anchor, from its checkout and as the intended user:

```sh
nix develop -c just link-checkout "${XDG_DATA_HOME:-$HOME/.local/share}/nixfiles"
```

If `dotfiles.anchor` was overridden, pass that exact configured path instead.
The command discovers the current checkout and refuses to replace a real file
or directory. Moving the checkout requires refreshing this one anchor.

Use an explicit host for `check-host`, `plan`, `build`, and `diff`. Once a complete
build and its changes have been reviewed, the matching NixOS machine can use
`just test-host <host>` for temporary activation, followed by `just switch` when
its operational checks succeed. `just switch` defaults to the current hostname;
an explicit `just switch <host>` is also supported. These actions are not part of repository tests.
The recipes reject activation here and require the matching local hostname and
system store. Follow the [target validation and recovery procedure](modernization/baseline.md#validation-and-recovery)
for hardware checks, keeping a known-good generation, boot recovery, and rollback.

## Updates and recovery

`nh` is a Nix helper CLI providing build, switch, search, and cleanup commands.
This repository uses its cleanup service; the existing justfile workflows still
use Nix and nixos-rebuild directly. Shared cleanup runs weekly with
`--keep-since 7d --keep 2`. It retains recent generations and at least two
available generations even if both are older than a week. The old automatic
`nix-gc` schedule is disabled so a second cleanup policy cannot remove that
fallback. No checkout path is configured in nh.

Moon displays at most two system generations in systemd-boot. This boot-menu
limit controls presentation; the cleanup retention protects the underlying
generations. A first installation has only one until a second distinct system
generation exists. Keeping two generations does not itself establish that both
work. Retain and test a known-good generation during deployment.

Passwords can be supplied through `mkUser.hashedPasswordFile`, including an
agenix-decrypted hash. See [declarative password setup](modernization/user-profiles.md#declarative-passwords).
The [Moon build and testing guide](hosts/moon-testing.md) separates preparation
on this machine from checks on the actual device.

Update an explicit group, inspect the lock diff, and run the relevant checks:

```sh
nix develop -c just update-inputs nixpkgs home-manager
nix develop -c just check
nix develop -c just baseline
```

Update hardware, agenix, and Disko separately when appropriate. Keep their `follows` wiring
and one root nixpkgs revision. Flatpak updates remain a separate optional
`update-flatpak` task. None of these update recipes activates a system.
State versions describe compatibility choices; do not bump them with package pins.
The [input refresh report](modernization/input-refresh.md) records the current
accepted pins and upstream behavior changes.

A NixOS generation rollback does not revert live-linked source files or
application data. Restore the reviewed source revision as well when needed,
keeping unrelated local work intact. Preview configuration changes again before
reapplying. For missing files after relocation, check the NixOS anchor or rerun
chezmoi preview/apply from the new checkout; rebuilding packages cannot repair a
link to a missing external checkout.

Fresh-machine package installation, shell integration, complete NixOS builds,
boot/GPU/network testing, activation, and recovery drills remain deployment gates.
The temporary-home rehearsal does not claim those gates are complete.
