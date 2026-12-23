#!/usr/bin/env bash
set -euo pipefail

echo "==> [03] calpackOS (vm-test): Building SwayFX & macOS rice..."

export HOME=/tmp/build-home
export CARGO_HOME=/tmp/cargo
export GOPATH=/tmp/go
export GOCACHE=/tmp/go-cache
export XDG_CACHE_HOME=/tmp/cache
export USER=root
export LOGNAME=root
export TERM=xterm-256color
export DESKTOP_SESSION=sway
mkdir -p "${HOME}" "${CARGO_HOME}" "${GOPATH}" "${GOCACHE}" "${XDG_CACHE_HOME}" /tmp/src

if [[ ! -d /var/roothome ]]; then
  touch /tmp/.calpackos-created-roothome
  mkdir -p -m 0700 /var/roothome
fi

dnf install -y --setopt=install_weak_deps=False --setopt=tsflags=nodocs \
  dnf5-plugins \
  waybar \
  fuzzel \
  SwayNotificationCenter \
  glib2 \
  gtk3 \
  gtk4 \
  gtk-layer-shell \
  gtk4-layer-shell \
  gtk-update-icon-cache \
  librsvg2 \
  libxml2 \
  rsms-inter-fonts \
  jetbrains-mono-fonts \
  google-noto-sans-fonts \
  google-noto-color-emoji-fonts \
  fontawesome-7-free-fonts \
  qt6-qtwayland \
  curl \
  unzip \
  tar

SWAYFX_COPR=""
if dnf copr enable -y swayfx/swayfx; then
  SWAYFX_COPR="swayfx/swayfx"
elif dnf copr enable -y mochaa/swayfx; then
  SWAYFX_COPR="mochaa/swayfx"
else
  echo "ERROR: Unable to enable a SwayFX COPR repository." >&2
  exit 1
fi

dnf install -y --allowerasing --setopt=install_weak_deps=False --setopt=tsflags=nodocs swayfx
dnf install -y --setopt=install_weak_deps=False --setopt=tsflags=nodocs swaylock-effects 2>/dev/null || true
dnf copr disable -y "${SWAYFX_COPR}" || true

mkdir -p /usr/share/fonts/nerd-fonts
curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.tar.xz" -o /tmp/nerd-symbols.tar.xz
tar -xf /tmp/nerd-symbols.tar.xz -C /usr/share/fonts/nerd-fonts --wildcards '*.ttf'
rm -f /tmp/nerd-symbols.tar.xz
fc-cache -f

# Build dependencies (removed cleanly at the end of this script)
dnf install -y --setopt=install_weak_deps=False --setopt=tsflags=nodocs \
  rust \
  cargo \
  gcc \
  make \
  pkgconf \
  pkgconf-pkg-config \
  gtk3-devel \
  gtk-layer-shell-devel \
  gtk4-devel \
  gtk4-layer-shell-devel \
  glib2-devel \
  gobject-introspection-devel \
  sassc

git clone --depth 1 https://github.com/jasonherald/nwg-dock.git /tmp/src/nwg-dock-rs
(cd /tmp/src/nwg-dock-rs && cargo build --release)
make -C /tmp/src/nwg-dock-rs install-bin install-data PREFIX=/usr
chmod 0755 /usr/bin/nwg-dock

git clone --depth 1 https://github.com/vinceliuice/WhiteSur-gtk-theme.git /tmp/src/WhiteSur-gtk-theme
(
  cd /tmp/src/WhiteSur-gtk-theme
  ./install.sh --silent-mode -d /usr/share/themes -c dark -o normal --round || {
    cat /tmp/WhiteSur.lock/error_log.txt >&2 2>/dev/null || true
    exit 1
  }
)

if [[ -d /usr/share/themes/WhiteSur-Dark/gtk-4.0 ]]; then
  mkdir -p /etc/skel/.config/gtk-4.0
  cp -rf /usr/share/themes/WhiteSur-Dark/gtk-4.0/{gtk.css,gtk-dark.css,assets,windows-assets} /etc/skel/.config/gtk-4.0/ || true
fi

git clone --depth 1 https://github.com/vinceliuice/WhiteSur-icon-theme.git /tmp/src/WhiteSur-icon-theme
(
  cd /tmp/src/WhiteSur-icon-theme
  ./install.sh -d /usr/share/icons
)

git clone --depth 1 https://github.com/vinceliuice/WhiteSur-cursors.git /tmp/src/WhiteSur-cursors
mkdir -p /usr/share/icons/WhiteSur-cursors
cp -rf /tmp/src/WhiteSur-cursors/dist/* /usr/share/icons/WhiteSur-cursors/

# Cleanly remove temporary build toolchain and devel headers
dnf remove -y \
  rust \
  cargo \
  gcc \
  make \
  pkgconf \
  pkgconf-pkg-config \
  gtk3-devel \
  gtk-layer-shell-devel \
  gtk4-devel \
  gtk4-layer-shell-devel \
  glib2-devel \
  gobject-introspection-devel \
  sassc \
  || true
