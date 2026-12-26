#!/usr/bin/env bash
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

require_fedora() {
  [[ -r /etc/os-release ]] || die 'Cannot detect the operating system.'
  local ID=""
  # shellcheck disable=SC1091
  source /etc/os-release
  [[ "$ID" == fedora ]] || die 'This installer supports Fedora Linux only.'
  command -v dnf >/dev/null || die 'DNF is not available.'
  command -v rpm >/dev/null || die 'RPM is not available.'
}

# Clone a pinned revision into a new directory. Never follow a mutable branch.
fetch_revision() {
  local url="$1" revision="$2" dest="$3"
  [[ "$revision" =~ ^[0-9a-f]{40}$ ]] || die "Invalid pinned revision: $revision"
  git init -q "$dest"
  git -C "$dest" remote add origin "$url"
  git -C "$dest" fetch --depth 1 origin "$revision"
  git -C "$dest" checkout --detach FETCH_HEAD
  [[ "$(git -C "$dest" rev-parse HEAD)" == "$revision" ]] || die 'Revision mismatch'
}

require_nvim_version() {
  local version major minor
  version="$(nvim --version | sed -n '1s/^NVIM v\([0-9]*\)\.\([0-9]*\).*/\1 \2/p')"
  read -r major minor <<< "$version"
  [[ "$major" =~ ^[0-9]+$ && "$minor" =~ ^[0-9]+$ ]] || die 'Could not determine Neovim version.'
  (( major > 0 || minor >= 12 )) || die 'joaostack-nvim needs Neovim >= 0.12. Upgrade Neovim or use --skip-nvim.'
}
