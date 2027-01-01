# Nixfiles

Personal NixOS configurations for `jupiter`, `mars`,
[`moon` (Surface Go 3)](docs/hosts/moon.md), and
[`europa` (Oracle Cloud VPS)](docs/hosts/europa.md). The workstations use Home
Manager. Moon was installed successfully, reported on 2026-10-29, with camera,
pen, rotation, and folio keyboard working. Development and repository checks
continue from Ubuntu; device-specific follow-up checks are tracked separately.

Start with the [setup and maintenance guide](docs/maintenance.md).
For a device installation, follow the [installation walkthrough](docs/install.md).

## Development

From the checkout, use the flake's development shell with Nix and flakes enabled.

```sh
nix develop -c just check
nix develop -c just hosts
nix develop -c just check-host jupiter
nix develop -c just plan jupiter
```

Run `nix develop` for an interactive shell, or call `just` directly if the tools
are already installed. Both NixOS user profiles include `just` for day-to-day
recipes such as `just remap-keyboard "Keyboard Name"`.

`check` lints recipes, parses Nix, and exercises portable files in temporary homes.
`check-host` evaluates the chosen system; `plan` requests its build plan. Neither
activates anything or refreshes the lockfile. Complete builds and closure
comparisons use the separate `build <host>` and `diff <host> <previous-store-path>`
tasks. See [all workflows](docs/modernization/workflows.md).

## Validation

```sh
nix develop -c just baseline
nix develop -c just test-portable-nix
```

The baseline checks `jupiter`, `mars`, and `moon` and records warnings, packages,
policy, and build plans. The portable rehearsal applies the complete chezmoi tree into
one temporary home, checks every native link, relocates the checkout, and runs
pinned applications. Focused `test-*-nix` tasks check individual app integrations.
Reports are written to fresh temporary directories. These are evaluation and
application tests; they do not prove complete NixOS builds or hardware operation.

Host recipes and the baseline use the configured Nix store. Focused tests that
require an isolated store use the ignored `.nixfiles/nix-test` directory. Set
`NIXFILES_TEST_ROOT` to use another absolute scratch path for those tests.

See the [store settings](docs/maintenance.md#run-checks-with-a-writable-nix-store)
and [portable validation results](docs/modernization/portable-validation.md).

## Layout and ownership

Host definitions live in `src/hosts/`, shared NixOS/Home Manager modules in
`src/modules/`, and user composition/packages in `src/home/`. Native settings live
in `src/dotfiles/`; `src/chezmoi/` points to them without duplicating settings.
The checkout can live anywhere. NixOS uses a configurable user-local live-link
anchor; chezmoi discovers its source location. Use one deployment owner per home.

Vim and Bottom (`btm`) are installed system-wide on every NixOS host.
Neovim and Emacs are retained. Editor helpers stay global; project compilers,
runtimes, and notebooks belong to projects. The Rust overlay/global toolchain
and Helix are removed.

The [modernization plan](docs/modernization/plan.md) links the migration history
and recorded decisions. The [input refresh](docs/modernization/input-refresh.md)
records current pins, compatibility fixes, and accepted upstream changes.
