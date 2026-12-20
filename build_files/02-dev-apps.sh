#!/usr/bin/env bash
set -euo pipefail

echo "==> [02] calpackOS: Installing desktop applications & developer toolchains..."

# Add official VSCodium RPM repository
cat <<'EOF' > /etc/yum.repos.d/vscodium.repo
[gitlab.com_paulcarroty_vscodium_repo]
name=download.vscodium.com
baseurl=https://download.vscodium.com/rpms/
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=https://gitlab.com/paulcarroty/vscodium-deb-rpm-repo/-/raw/master/pub.gpg
metadata_expire=1h
EOF

# Core apps, minimal Nautilus (no GNOME desktop bloat), VSCodium, compilers, and utilities
dnf install -y --setopt=install_weak_deps=False \
  firefox \
  kitty \
  nautilus \
  gvfs \
  gvfs-mtp \
  file-roller \
  sushi \
  codium \
  git \
  gh \
  python3 \
  python3-pip \
  python3-virtualenv \
  gcc \
  gcc-c++ \
  clang \
  clang-tools-extra \
  cmake \
  ninja-build \
  make \
  gdb \
  pkgconf \
  pkgconf-pkg-config \
  java-latest-openjdk-devel \
  rust \
  cargo \
  rust-analyzer \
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
  python3-i3ipc \
  imv \
  mpv \
  flatpak \
  xdg-user-dirs

# Ensure Firefox distribution policies are discovered on Fedora lib64 layouts
if [[ -d /usr/lib64/firefox && -f /etc/firefox/policies/policies.json ]]; then
  mkdir -p /usr/lib64/firefox/distribution
  ln -sfn /etc/firefox/policies/policies.json /usr/lib64/firefox/distribution/policies.json
fi

# Force native Wayland flag for VSCodium desktop launchers (Spotlight / Dock)
if [[ -f /usr/share/applications/codium.desktop ]]; then
  sed -i 's|Exec=/usr/share/codium/codium |Exec=/usr/share/codium/codium --ozone-platform=wayland |g' /usr/share/applications/codium.desktop
  sed -i 's|Exec=/usr/bin/codium |Exec=/usr/bin/codium --ozone-platform=wayland |g' /usr/share/applications/codium.desktop
fi

# Enable first-boot Flathub setup service for immutable app support
systemctl enable calpackos-flathub.service

echo "==> [02] Applications & developer tools installed successfully."
