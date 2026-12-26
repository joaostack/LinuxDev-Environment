#!/usr/bin/env bash
DOTFILES_URL="https://github.com/joaostack/dotfiles.git"
DOTFILES_REV="be596dcc526919f61ed5f45e6c8d5f154bd0ee25"
NVIM_URL="https://github.com/joaostack/joaostack-nvim.git"
NVIM_REV="eb9a8d872a4065152c39a992a80a64876de648a5"

preflight_dotfiles() {
  local target
  for target in "$HOME/.zshrc" "$HOME/.tmux.conf" "$config_home/starship.toml" "$config_home/fastfetch/config.jsonc"; do
    if [[ -e "$target" && ! -f "$target" && ! -L "$target" ]]; then
      die "Not a regular configuration file: $target"
    fi
  done
}

install_dotfiles() (
  local tmp
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' EXIT
  fetch_revision "$DOTFILES_URL" "$DOTFILES_REV" "$tmp/dotfiles"
  # Reuse upstream installation and private timestamped backups. It also
  # installs the pinned Oh My Zsh and plugins when they are missing.
  bash "$tmp/dotfiles/install.sh"
)

install_nvim() (
  local parent stage backup=""
  if [[ -e "$nvim_target" || -L "$nvim_target" ]]; then
    if ! "$replace_nvim"; then printf 'Preserved existing Neovim config: %s\n' "$nvim_target"; return 0; fi
  fi
  parent="$(dirname -- "$nvim_target")"
  mkdir -p "$parent"
  stage="$(mktemp -d "$parent/.linuxdev-nvim.XXXXXX")"
  trap 'rm -rf -- "$stage"' EXIT
  fetch_revision "$NVIM_URL" "$NVIM_REV" "$stage/config"
  [[ -f "$stage/config/init.lua" ]] || die 'Neovim source has no init.lua'
  if [[ -e "$nvim_target" || -L "$nvim_target" ]]; then
    mkdir -p "$state_home/linuxdev-environment/backups"
    backup="$(mktemp -d "$state_home/linuxdev-environment/backups/nvim-XXXXXX")"
    chmod 700 "$backup"
    # Copy, then move into a sibling staging directory so rollback is a
    # same-filesystem rename even if state_home is on a different device.
    cp -a -- "$nvim_target" "$backup/nvim"
    printf 'Backup: %s/nvim\n' "$backup"
    mv -T -- "$nvim_target" "$stage/previous"
  fi
  if ! mv -T -- "$stage/config" "$nvim_target"; then
    if [[ -e "$stage/previous" || -L "$stage/previous" ]]; then
      if ! mv -T -- "$stage/previous" "$nvim_target"; then
        # Never delete the previous config if rollback fails.
        trap - EXIT
        die "Restore failed; previous config retained in $stage/previous and $backup/nvim"
      fi
    fi
    die 'Could not activate Neovim config.'
  fi
  printf 'Installed Neovim config: %s\n' "$nvim_target"
)

set_login_shell() {
  local zsh_path
  zsh_path="$(command -v zsh)"
  grep -Fxq "$zsh_path" /etc/shells || die "Zsh is not in /etc/shells: $zsh_path"
  if [[ "${SHELL:-}" == "$zsh_path" ]]; then
    printf 'Zsh is already your login shell.\n'
  else
    chsh -s "$zsh_path"
  fi
}
