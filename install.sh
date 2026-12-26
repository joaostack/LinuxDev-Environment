#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/lib/common.sh"
source "$ROOT/modules/packages.sh"
source "$ROOT/modules/config.sh"

profile=dotnet
apply=false
with_zsh=false
replace_nvim=false
dotfiles=true
neovim=true

usage() {
  cat <<'HELP'
LinuxDev Environment — Fedora
Usage: bash install.sh [--dry-run | --apply] [options]

  --dry-run           Show the plan without writes, sudo or downloads (default).
  --apply             Install missing packages and configure the environment.
  --profile core      Shell, editor, Python, Node.js and Go.
  --profile dotnet    Core + .NET SDK 10 (default).
  --profile full      Dotnet + Rust and Podman.
  --skip-dotfiles     Keep your shell configuration untouched.
  --skip-nvim         Keep your Neovim configuration untouched.
  --replace-nvim      Back up and replace an existing Neovim config.
  --set-zsh           Explicitly change your login shell to Zsh.
  -h, --help          Print this help.

Run as your normal user, never as root.
HELP
}
while (($#)); do
  case "$1" in
    --dry-run) apply=false ;;
    --apply) apply=true ;;
    --profile) shift; (($#)) || die 'Missing profile'; profile="$1" ;;
    --skip-dotfiles) dotfiles=false ;;
    --skip-nvim) neovim=false ;;
    --replace-nvim) replace_nvim=true ;;
    --set-zsh) with_zsh=true ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown option: $1" ;;
  esac
  shift
done
case "$profile" in core|dotnet|full) ;; *) die "Unknown profile: $profile" ;; esac
if "$replace_nvim" && ! "$neovim"; then die '--replace-nvim conflicts with --skip-nvim'; fi
(( EUID != 0 )) || die 'Run as a normal user, not root.'
require_fedora
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
nvim_target="$config_home/nvim"
collect_packages
printf '\nLINUXDEV / FEDORA\nProfile: %s\n' "$profile"
printf 'Mode: %s\n' "$(if "$apply"; then printf apply; else printf dry-run; fi)"
printf 'Packages missing: %s\n' "${packages[*]:-none}"
printf 'Dotfiles: %s\n' "$(if "$dotfiles"; then printf '%s' 'install (upstream backups)'; else printf skip; fi)"
if "$neovim"; then
  if [[ -e "$nvim_target" || -L "$nvim_target" ]]; then
    if "$replace_nvim"; then printf 'Neovim: back up and replace %s\n' "$nvim_target"
    else printf 'Neovim: preserve existing %s\n' "$nvim_target"; fi
  else printf 'Neovim: clone into %s\n' "$nvim_target"; fi
else printf 'Neovim: skip\n'; fi
printf 'Login shell: %s\n' "$(if "$with_zsh"; then printf 'set Zsh'; else printf 'unchanged'; fi)"
printf 'Pinned dotfiles: %s\nPinned editor: %s\n' "$DOTFILES_REV" "$NVIM_REV"
if ! "$apply"; then printf '\nDry run complete. Nothing changed.\n'; exit 0; fi

if "$dotfiles"; then preflight_dotfiles; fi
install_packages
if "$neovim"; then require_nvim_version; fi
if "$dotfiles"; then install_dotfiles; fi
if "$neovim"; then install_nvim; fi
if "$with_zsh"; then set_login_shell; fi
printf '\nSetup finished. Open a new terminal or run: exec zsh\n'
if "$neovim"; then printf 'Open Neovim and run :Lazy install, :MasonInstallAll and :TSInstallAll as needed.\n'; fi
printf 'No GNOME, firewall or SELinux settings were changed.\n'
