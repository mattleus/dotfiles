#!/usr/bin/env bash
set -euo pipefail
# Resolve the symlink chain (e.g. ~/.local/bin/rebuild -> ~/.dotfiles/rebuild.sh
# -> <repo>/rebuild.sh) back to the real repo file before deriving DIR; otherwise
# DIR ends up in .local/bin and ~/.dotfiles gets pointed at .nix-less territory.
SOURCE="${BASH_SOURCE[0]}"
while [ -L "$SOURCE" ]; do SOURCE="$(readlink "$SOURCE")"; done
DIR="$(cd "$(dirname "$SOURCE")" && pwd -P)"
ln -sfn "$DIR" ~/.dotfiles

# Always call darwin-rebuild by absolute path: sudo's secure_path has no
# /run/current-system/sw/bin on it, so a bare `sudo darwin-rebuild` fails.
# And macOS can wipe /run/current-system (observed 2026-12-17), leaving no
# darwin-rebuild anywhere on PATH - then bootstrap from the last build via the
# repo's `result` symlink; the switch recreates /run/current-system.
if [ -x /run/current-system/sw/bin/darwin-rebuild ]; then
  exec sudo /run/current-system/sw/bin/darwin-rebuild switch --flake ~/.dotfiles#mac
elif [ -x "$DIR/result/sw/bin/darwin-rebuild" ]; then
  exec sudo "$DIR/result/sw/bin/darwin-rebuild" switch --flake ~/.dotfiles#mac
else
  echo "darwin-rebuild not found: /run/current-system is gone and $DIR/result doesn't point at a build" >&2
  exit 1
fi
