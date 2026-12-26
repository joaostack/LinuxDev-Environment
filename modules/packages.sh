#!/usr/bin/env bash
collect_packages() {
  local pkg
  local -a requested=(
    git curl tar unzip zsh starship tmux fastfetch fzf eza bat ripgrep ncurses
    neovim gcc gcc-c++ make tree-sitter-cli nodejs nodejs-npm golang
    python3 python3-pip fontconfig
  )
  if [[ "$profile" == dotnet || "$profile" == full ]]; then
    requested+=(dotnet-sdk-10.0)
  fi
  if [[ "$profile" == full ]]; then
    requested+=(rust cargo podman)
  fi
  packages=()
  for pkg in "${requested[@]}"; do
    rpm -q --quiet "$pkg" || packages+=("$pkg")
  done
}
install_packages() {
  if (( ${#packages[@]} )); then
    command -v sudo >/dev/null || die 'sudo is required to install RPM packages.'
    sudo dnf install -y "${packages[@]}"
  else
    printf 'All requested RPM packages are present.\n'
  fi
}
