#!/usr/bin/env bash
set -Eeuo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fixture="$(mktemp -d)"
trap 'rm -rf -- "$fixture"' EXIT
export HOME="$fixture/home"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_STATE_HOME="$HOME/.local/state"
export TRACE="$fixture/trace"
mkdir -p "$HOME" "$fixture/bin"
export PATH="$fixture/bin:$PATH"
: > "$TRACE"

cat > "$fixture/bin/rpm" <<'MOCK'
#!/usr/bin/env bash
[[ "${MISSING_PACKAGE:-}" != "${*: -1}" ]]
MOCK
cat > "$fixture/bin/dnf" <<'MOCK'
#!/usr/bin/env bash
printf 'Unexpected direct DNF invocation\n' >&2
exit 99
MOCK
cat > "$fixture/bin/sudo" <<'MOCK'
#!/usr/bin/env bash
printf 'sudo %s\n' "$*" >> "$TRACE"
exit 0
MOCK
cat > "$fixture/bin/nvim" <<'MOCK'
#!/usr/bin/env bash
printf 'NVIM v%s\n' "${NVIM_TEST_VERSION:-0.13.0}"
MOCK
cat > "$fixture/bin/git" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
printf 'git %s\n' "$*" >> "$TRACE"
if [[ "$1" == init ]]; then
  mkdir -p "$3"; exit 0
fi
[[ "$1" == -C ]]
dest="$2"; shift 2
case "$1" in
  remote) printf '%s' "$4" > "$dest/.url" ;;
  fetch) printf '%s' "${*: -1}" > "$dest/.revision" ;;
  checkout)
    url="$(cat "$dest/.url")"
    if [[ "$url" == */dotfiles.git ]]; then
      cat > "$dest/install.sh" <<'SCRIPT'
#!/usr/bin/env bash
printf 'dotfiles installed\n' >> "$TRACE"
SCRIPT
    elif [[ "$url" == */joaostack-nvim.git ]]; then
      printf '%s\n' '-- editor fixture' > "$dest/init.lua"
    else
      exit 44
    fi
    ;;
  rev-parse) cat "$dest/.revision" ;;
  *) exit 43 ;;
esac
MOCK
chmod +x "$fixture/bin/"*

for script in "$root/install.sh" "$root"/lib/*.sh "$root"/modules/*.sh "$root/tests/smoke.sh"; do bash -n "$script"; done
printf 'PASS Bash syntax\n'
run() { bash "$root/install.sh" "$@"; }
out="$(run --dry-run --profile full)"
[[ "$out" == *'Dry run complete. Nothing changed.'* ]]
[[ ! -e "$XDG_CONFIG_HOME" && ! -e "$XDG_STATE_HOME" && ! -s "$TRACE" ]]
printf 'PASS dry run has no mutation, sudo or Git\n'

out="$(MISSING_PACKAGE=dotnet-sdk-10.0 run --profile core)"
[[ "$out" == *'Packages missing: none'* ]]
out="$(MISSING_PACKAGE=dotnet-sdk-10.0 run --profile dotnet)"
[[ "$out" == *'Packages missing: dotnet-sdk-10.0'* ]]
out="$(MISSING_PACKAGE=podman run --profile full)"
[[ "$out" == *'Packages missing: podman'* ]]
printf 'PASS profile dependency selection\n'
if run --profile nonsense >/dev/null 2>&1; then exit 1; fi
if run --unknown >/dev/null 2>&1; then exit 1; fi
if run --replace-nvim --skip-nvim >/dev/null 2>&1; then exit 1; fi
printf 'PASS invalid options rejected\n'

out="$(NVIM_TEST_VERSION=0.11.0 run --apply --skip-dotfiles 2>&1)" && exit 1 || :
[[ "$out" == *'needs Neovim >= 0.12'* && ! -e "$XDG_CONFIG_HOME/nvim" && ! -s "$TRACE" ]]
printf 'PASS Neovim minimum version guard\n'

run --apply --profile core > "$fixture/first.out"
[[ -f "$XDG_CONFIG_HOME/nvim/init.lua" && -d "$XDG_CONFIG_HOME/nvim" ]]
grep -Fq 'dotfiles installed' "$TRACE"
grep -Fq 'fetch --depth 1 origin be596dcc526919f61ed5f45e6c8d5f154bd0ee25' "$TRACE"
grep -Fq 'fetch --depth 1 origin eb9a8d872a4065152c39a992a80a64876de648a5' "$TRACE"
! grep -q '^sudo' "$TRACE"
printf 'PASS pinned checkout and upstream integration\n'

printf '%s\n' 'local custom config' > "$XDG_CONFIG_HOME/nvim/local.lua"
: > "$TRACE"
run --apply --skip-dotfiles > "$fixture/preserve.out"
grep -Fq 'Preserved existing' "$fixture/preserve.out"
[[ "$(cat "$XDG_CONFIG_HOME/nvim/local.lua")" == 'local custom config' && ! -s "$TRACE" ]]
printf 'PASS pre-existing editor config preserved\n'

run --apply --skip-dotfiles --replace-nvim > "$fixture/replace.out"
backup="$(find "$XDG_STATE_HOME/linuxdev-environment/backups" -type f -name local.lua)"
[[ -n "$backup" && "$(cat "$backup")" == 'local custom config' ]]
[[ ! -e "$XDG_CONFIG_HOME/nvim/local.lua" && -f "$XDG_CONFIG_HOME/nvim/init.lua" ]]
printf 'PASS explicit replacement backs up old configuration\n'

: > "$TRACE"
MISSING_PACKAGE=podman run --apply --profile full --skip-dotfiles --skip-nvim > "$fixture/packages.out"
[[ "$(cat "$TRACE")" == 'sudo dnf install -y podman' ]]
printf 'PASS only missing RPMs requested\n'

printf '9 checks passed. No real config or packages changed.\n'
