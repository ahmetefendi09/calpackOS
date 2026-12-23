#!/usr/bin/env bash
set -euo pipefail

echo "==> [02] calpackOS (vm-test): Installing minimal desktop tools..."

dnf install -y --setopt=install_weak_deps=False --setopt=tsflags=nodocs \
  kitty \
  git \
  fastfetch \
  grim \
  slurp \
  wl-clipboard \
  cliphist \
  brightnessctl \
  playerctl \
  swaylock \
  swayidle \
  swaybg \
  python3 \
  python3-i3ipc \
  imv \
  xdg-user-dirs
