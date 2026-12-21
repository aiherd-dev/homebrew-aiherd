#!/usr/bin/env bash
# Canonical source for https://aiherd.dev/install.sh.
# Installs the headless herd as the current user's systemd service.
set -euo pipefail

fail() { printf 'AIHerd: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || fail "Install $1, then run this installer again."; }

[ "$(uname -s)" = Linux ] || fail 'This installer is for Linux. On macOS use: brew install aiherd-dev/aiherd/aih'
case "$(uname -m)" in
  x86_64|amd64) arch=x86_64 ;;
  aarch64|arm64) arch=aarch64 ;;
  *) fail 'Linux releases support x86_64 and aarch64 (ARM64).' ;;
esac
for tool in curl tar sha256sum awk grep install mktemp seq id; do need "$tool"; done
# The installed gateway embeds this script and supplies a private staging
# directory. In that mode never configure the account, signal a service, or
# choose a version on behalf of the caller.
stage=${AIHERD_UPDATE_STAGE:-}
if [ -n "$stage" ]; then
  [ -d "$stage" ] && [ -n "${AIHERD_VERSION:-}" ] || fail 'Missing update directory or release.'
  curl() { command curl -q --proto '=https' --proto-redir '=https' --connect-timeout 15 --max-time 180 --retry-max-time 240 "$@"; }
fi
systemd=no
if [ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1 && command -v loginctl >/dev/null 2>&1; then
  systemd=yes
fi

repo=https://github.com/aiherd-dev/homebrew-aiherd
version=${AIHERD_VERSION:-}
if [ -z "$version" ]; then
  release=$(curl --fail --silent --show-error --location --head --output /dev/null --write-out '%{url_effective}' "$repo/releases/latest")
  version=${release##*/}
fi
version=${version#v}
printf '%s\n' "$version" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || fail 'Could not resolve a stable AIHerd release.'
base="$repo/releases/download/v$version"
libc=${AIHERD_LINUX_LIBC:-auto}
if [ "$libc" = auto ]; then
  status=$(curl --silent --show-error --location --head --output /dev/null --write-out '%{http_code}' "$base/aiherd-${version}-${arch}-linux-musl-terminal.tar.gz") || fail 'Could not check the static Linux release.'
  case "$status" in
    200) libc=musl ;;
    404) libc=gnu ;;
    *) fail "Static release lookup returned HTTP $status. Try again later." ;;
  esac
fi
case "$libc" in
  musl) ;;
  gnu)
    need getconf
    need ldd
    detected_libc=$(getconf GNU_LIBC_VERSION 2>/dev/null) || fail 'This older release requires glibc. Select a release with a static musl package.'
    if ! printf '%s\n' "$detected_libc" | awk '$1 == "glibc" { split($2, v, "."); if (v[1] > 2 || (v[1] == 2 && v[2] >= 39)) ok=1 } END { exit !ok }'; then
      fail "This GNU package needs glibc 2.39 or newer; found $detected_libc. Select a release with a static musl package."
    fi
    ;;
  *) fail 'AIHERD_LINUX_LIBC must be auto, musl or gnu.' ;;
esac
archive="aiherd-${version}-${arch}-linux-${libc}-terminal.tar.gz"
work=$(mktemp -d "${TMPDIR:-/tmp}/aih-install.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
umask 077

printf 'Downloading AIHerd %s for headless Linux (%s, %s)…\n' "$version" "$arch" "$libc"
curl --fail --show-error --location --retry 3 --output "$work/$archive" "$base/$archive" || fail "No $arch Linux $libc package is available for v$version. Check $repo/releases."
curl --fail --silent --show-error --location --retry 3 --output "$work/checksum" "$base/$archive.sha256"
expected=$(awk 'NR == 1 { print $1 }' "$work/checksum")
printf '%s\n' "$expected" | grep -Eq '^[0-9a-fA-F]{64}$' || fail 'Invalid release checksum.'
actual=$(sha256sum "$work/$archive" | awk '{ print $1 }')
[ "$actual" = "$expected" ] || fail 'Release checksum mismatch. Nothing was installed.'

mkdir "$work/package"
tar -xzf "$work/$archive" --strip-components=1 -C "$work/package"
for binary in aih aih-tty aih-fdkeeper aih-rdpauth; do
  [ -f "$work/package/bin/$binary" ] && [ ! -L "$work/package/bin/$binary" ] || fail "Release is missing bin/$binary."
  if [ "$libc" = gnu ]; then
    if ! libraries=$(ldd "$work/package/bin/$binary" 2>&1) || printf '%s\n' "$libraries" | grep -q 'not found'; then
      printf '%s\n' "$libraries" >&2
      fail 'Missing runtime libraries. On Ubuntu/Debian run: sudo apt-get install libgomp1 libstdc++6 libgcc-s1'
    fi
  fi
done
release_version=$("$work/package/bin/aih" --version)
printf '%s\n' "$release_version"
release_version=${release_version#aih }

if [ -n "$stage" ]; then
  [ "${release_version%%+*}" = "v$version" ] || fail 'The downloaded gateway reports a different version.'
  for binary in aih aih-tty aih-fdkeeper aih-rdpauth; do
    install -m 755 "$work/package/bin/$binary" "$stage/$binary"
  done
  exit 0
fi

bindir=${AIHERD_BIN_DIR:-$HOME/.local/bin}
case "$bindir" in /*) ;; *) fail 'AIHERD_BIN_DIR must be an absolute path.' ;; esac
mkdir -p "$bindir"
# Coordinate with a running service installing a phone-requested update.
exec 9<"$bindir"
if command -v flock >/dev/null 2>&1; then
  flock -n 9 || fail 'Another AIHerd installation is in progress.'
fi
for binary in aih aih-tty aih-fdkeeper aih-rdpauth; do
  install -m 755 "$work/package/bin/$binary" "$bindir/.$binary-install-$$"
  mv -f "$bindir/.$binary-install-$$" "$bindir/$binary"
done

# Never source startup files or interpolate an install path into shell code.
add_path_line() {
  local file=$1 line=$2 previous=$3 number
  if [ -L "$file" ] || { [ -e "$file" ] && [ ! -f "$file" ]; }; then
    printf 'Skipping %s. Add ~/.local/bin to PATH manually if needed.\n' "$file" >&2
    return
  fi
  if [ -f "$file" ]; then
    # Upgrade only the unmodified two-line block from the previous installer.
    if ! number=$(awk -v old="$previous" 'marker && $0 == old {print NR; exit} {marker = ($0 == "# AIHerd CLI")}' "$file"); then
      printf 'Could not read %s. Leaving it unchanged.\n' "$file" >&2
      return
    fi
    if [ -n "$number" ]; then
      sed -i "${number}c\\$line" "$file" || printf 'Could not update %s.\n' "$file" >&2
      return
    fi
    if grep -Fqx -- "$line" "$file"; then return; fi
  fi
  if [[ ":$PATH:" == *":$bindir:"* ]]; then return; fi
  if printf '\n# AIHerd CLI\n%s\n' "$line" >> "$file"; then
    printf 'Appended ~/.local/bin to PATH in %s\n' "$file"
  else
    printf 'Could not update %s. Add ~/.local/bin to your PATH manually.\n' "$file" >&2
  fi
}

# Let the user's shell expand HOME and PATH when it reads the file.
# shellcheck disable=SC2016
configure_path() {
  [ "$bindir" = "$HOME/.local/bin" ] || return 0
  local shell=${SHELL:-/bin/bash} profile dir
  local previous='if [ -x "$HOME/.local/bin/aih" ] && [ "$(command -v aih)" != "$HOME/.local/bin/aih" ]; then export PATH="$HOME/.local/bin:$PATH"; fi'
  local line='case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$PATH:$HOME/.local/bin" ;; esac'
  case "${shell##*/}" in
    bash)
      add_path_line "$HOME/.bashrc" "$line" "$previous"
      # Login Bash reads only the first available profile.
      for profile in .bash_profile .bash_login .profile; do
        if [ -f "$HOME/$profile" ]; then break; fi
      done
      add_path_line "$HOME/$profile" "$line" "$previous" ;;
    zsh) add_path_line "${ZDOTDIR:-$HOME}/.zshrc" "$line" "$previous" ;;
    fish)
      dir=${XDG_CONFIG_HOME:-$HOME/.config}/fish/conf.d
      if [[ ":$PATH:" != *":$bindir:"* ]] || [ -f "$dir/aih.fish" ]; then
        previous='if test -x "$HOME/.local/bin/aih"; and not command -s aih | string match -q -- "$HOME/.local/bin/aih"; set -gx PATH "$HOME/.local/bin" $PATH; end'
        if mkdir -p "$dir"; then
          add_path_line "$dir/aih.fish" 'if not contains -- "$HOME/.local/bin" $PATH; set -gx PATH $PATH "$HOME/.local/bin"; end' "$previous"
        fi
      fi ;;
    *) add_path_line "$HOME/.profile" "$line" "$previous" ;;
  esac
  # The curl pipeline runs in a child process, so the caller needs this once.
  if [[ ":$PATH:" != *":$bindir:"* ]]; then
    printf '\nFor this terminal, run:\n  export PATH="$PATH:$HOME/.local/bin"\n'
  fi
}

configure_path
exec 9<&-
if [ "$systemd" = no ]; then
  printf '\nNo systemd here: AIHerd is installed in %s and runs in the foreground.\n' "$bindir"
  rm -rf "$work"
  trap - EXIT
  if [ "$#" -gt 0 ]; then exec "$bindir/aih" "$@"; fi
  exec "$bindir/aih" serve
fi

# Linger starts the user manager on boot and keeps it after the SSH session ends.
username=$(id -un)
linger=$(loginctl show-user "$username" --property=Linger --value 2>/dev/null || true)
if [ "$linger" != yes ]; then
  printf 'Enabling service startup at boot and after SSH logout…\n'
  if ! loginctl enable-linger --no-ask-password "$username"; then
    need sudo
    sudo loginctl enable-linger "$username" || fail "Enable lingering with: sudo loginctl enable-linger $username"
  fi
fi
export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
export DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}
for _ in $(seq 1 30); do
  if systemctl --user show-environment >/dev/null 2>&1; then break; fi
  sleep 1
done
systemctl --user show-environment >/dev/null 2>&1 || fail 'No systemd user manager is available. Reconnect with SSH after enabling lingering, then rerun the installer.'

"$bindir/aih" install-systemd
config=${XDG_CONFIG_HOME:-$HOME/.config}
case "$config" in /*) ;; *) config=$HOME/.config ;; esac
dropin="$config/systemd/user/aih.service.d/aih-installer.conf"
[ ! -L "$dropin" ] || fail "Refusing to replace the symlink at $dropin."
if [ -e "$dropin" ] && ! grep -q '^# Installed by AIHerd Linux installer$' "$dropin"; then
  fail "A custom installer override exists at $dropin. Keep or remove it before reinstalling."
fi
mkdir -p "${dropin%/*}"
# Keep this override identical to packaging/linux/headless.conf in the repo.
cat >"$dropin" <<'HEADLESS'
# Installed by AIHerd Linux installer
[Service]
Environment="PATH=%h/.local/bin:%h/.cargo/bin:%h/.bun/bin:/usr/local/bin:/usr/bin:/bin"
UnsetEnvironment=DISPLAY WAYLAND_DISPLAY
HEADLESS
systemctl --user daemon-reload

socket="$XDG_RUNTIME_DIR/aiherd.sock"
api() { curl --fail --silent --show-error --unix-socket "$socket" "$@"; }
main_pid() { systemctl --user show aih.service --property=MainPID --value; }
previous_pid=$(main_pid)
if [ "$previous_pid" = 0 ]; then
  systemctl --user start aih.service
else
  running_version=$(api --max-time 2 http://localhost/api/version) ||
    fail 'The running service did not answer on its default socket. It was left running.'
  if [ "$running_version" = "$release_version" ]; then
    previous_pid=0
  else
    [ "$(systemctl --user show aih.service --property=KillMode --value)" = process ] ||
      fail 'The running service needs KillMode=process to preserve its SSH keeper. It was left running.'
    [ "$(systemctl --user show aih.service --property=Restart --value)" = always ] ||
      fail 'The running service needs Restart=always for a graceful upgrade. It was left running.'
    api --max-time 5 -X POST http://localhost/api/panes/keep >/dev/null ||
      fail 'Could not enable session preservation. The existing service was left running.'
    # A failed SSH checkpoint makes the gateway stay online. A systemd restart
    # would force-kill it at TimeoutStopSec; signal only the main process and
    # let Restart=always start the successor after the gateway agrees to exit.
    [ "$(main_pid)" = "$previous_pid" ] ||
      fail 'The running service changed during upgrade. Rerun the installer.'
    systemctl --user kill --kill-who=main --signal=SIGTERM aih.service
  fi
fi

ready=no
for _ in $(seq 1 60); do
  pid=$(main_pid)
  if [ "$pid" != 0 ] && [ "$pid" != "$previous_pid" ] &&
     [ "$(api --max-time 2 http://localhost/api/version 2>/dev/null)" = "$release_version" ]; then
    ready=yes
    break
  fi
  sleep 1
done
if [ "$previous_pid" != 0 ] && [ "$(main_pid)" = "$previous_pid" ]; then
  fail 'The existing service did not exit and is still running. Check its SSH checkpoint logs with: journalctl --user -u aih.service'
fi
[ "$ready" = yes ] ||
  fail 'The installed release did not become ready. Check: journalctl --user -u aih.service'

# Prepare relay discovery now; authentication gates actual remote access.
# The server remembers this choice and restores it after service restarts.
api --max-time 60 -X POST http://localhost/api/relay >"$work/relay.json" ||
  fail 'The service did not prepare relay access. Check: journalctl --user -u aih.service'
if ! grep -Eq '"phase"[[:space:]]*:[[:space:]]*"serving"' "$work/relay.json"; then
  cat "$work/relay.json" >&2
  fail 'Relay discovery failed. Check: journalctl --user -u aih.service, then rerun the installer when connected.'
fi
systemctl --user is-active --quiet aih.service || fail 'The service stopped. Check: journalctl --user -u aih.service'

printf '\nAIHerd is installed and running as your user. Models download on first run.\n'
if [ "$#" -gt 0 ]; then
  rm -rf "$work"
  trap - EXIT
  exec "$bindir/aih" "$@"
fi
# Custom install directories are left out of shell startup files.
current=$(command -v aih || true)
if [ "$current" = "$bindir/aih" ] || { [ -z "$current" ] && [ "$bindir" = "$HOME/.local/bin" ]; }; then
  cli=aih
else
  printf -v cli '%q' "$bindir/aih"
fi
printf '\n1. Sign in to expose the herd:\n  %s login\n\nOpen the printed sign-in URL on your phone or another computer.\n\n2. Add your mobile device:\n  %s join\n\nScan the QR code or open the link, then approve pairing in this terminal.\n\nService status: systemctl --user status aih.service\nLogs: journalctl --user -u aih.service -f\n' "$cli" "$cli"
