#!/usr/bin/env bash
set -euo pipefail

echo "==> [03] calpackOS: Building Hyprland & macOS Sequoia/Sonoma rice..."

export HOME=/tmp/build-home
export CARGO_HOME=/tmp/cargo
export GOPATH=/tmp/go
export GOCACHE=/tmp/go-cache
export XDG_CACHE_HOME=/tmp/cache
export USER=root
export LOGNAME=root
export TERM=xterm-256color
export DESKTOP_SESSION=hyprland
mkdir -p "${HOME}" "${CARGO_HOME}" "${GOPATH}" "${GOCACHE}" "${XDG_CACHE_HOME}" /tmp/src

if [[ ! -d /var/roothome ]]; then
  touch /tmp/.calpackos-created-roothome
  mkdir -p -m 0700 /var/roothome
fi

dnf install -y --setopt=install_weak_deps=False \
  dnf5-plugins \
  waybar \
  fuzzel \
  SwayNotificationCenter \
  swaybg \
  swayidle \
  swaylock \
  gtk3 \
  gtk4 \
  gtk-layer-shell \
  gtk4-layer-shell \
  gtk-update-icon-cache \
  librsvg2 \
  libxml2 \
  rsms-inter-fonts \
  jetbrains-mono-fonts-all \
  google-noto-sans-fonts \
  google-noto-color-emoji-fonts \
  fontawesome-7-free-fonts \
  qt5-qtwayland \
  qt6-qtwayland \
  curl \
  unzip \
  tar

# Install Hyprland + portal (official Fedora repo first, COPR fallback)
if ! dnf install -y --allowerasing --setopt=install_weak_deps=False hyprland xdg-desktop-portal-hyprland; then
  dnf copr enable -y solopasha/hyprland
  dnf install -y --allowerasing --setopt=install_weak_deps=False hyprland xdg-desktop-portal-hyprland
  dnf copr disable -y solopasha/hyprland || true
fi

# Install Symbols Nerd Font Mono
mkdir -p /usr/share/fonts/nerd-fonts
curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.tar.xz" -o /tmp/nerd-symbols.tar.xz
tar -xf /tmp/nerd-symbols.tar.xz -C /usr/share/fonts/nerd-fonts --wildcards '*.ttf'
rm -f /tmp/nerd-symbols.tar.xz
fc-cache -f

# Build nwg-dock (Rust version supports Hyprland natively)
dnf install -y --setopt=install_weak_deps=False \
  golang \
  gtk3-devel \
  gtk-layer-shell-devel \
  gtk4-devel \
  gtk4-layer-shell-devel \
  glib2-devel \
  gobject-introspection-devel \
  sassc

BUILT_DOCK=0
if git clone --depth 1 https://github.com/jasonherald/nwg-dock.git /tmp/src/nwg-dock-rs; then
  if (cd /tmp/src/nwg-dock-rs && cargo build --release); then
    make -C /tmp/src/nwg-dock-rs install-bin install-data PREFIX=/usr
    chmod 0755 /usr/bin/nwg-dock
    BUILT_DOCK=1
  fi
fi

if [[ "${BUILT_DOCK}" -eq 0 ]]; then
  git clone --depth 1 https://github.com/nwg-piotr/nwg-dock-hyprland.git /tmp/src/nwg-dock-go
  (
    cd /tmp/src/nwg-dock-go
    go build -o /usr/bin/nwg-dock ./
    chmod 0755 /usr/bin/nwg-dock
    mkdir -p /usr/share/nwg-dock
    [[ -d images ]] && cp -r images /usr/share/nwg-dock/
    [[ -d config ]] && cp -r config/* /usr/share/nwg-dock/ || true
  )
fi

# WhiteSur GTK theme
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

# WhiteSur icons & cursors
git clone --depth 1 https://github.com/vinceliuice/WhiteSur-icon-theme.git /tmp/src/WhiteSur-icon-theme
(
  cd /tmp/src/WhiteSur-icon-theme
  ./install.sh -d /usr/share/icons
)

git clone --depth 1 https://github.com/vinceliuice/WhiteSur-cursors.git /tmp/src/WhiteSur-cursors
mkdir -p /usr/share/icons/WhiteSur-cursors
cp -rf /tmp/src/WhiteSur-cursors/dist/* /usr/share/icons/WhiteSur-cursors/

dnf remove -y --noautoremove \
  golang \
  gtk3-devel \
  gtk-layer-shell-devel \
  gtk4-devel \
  gtk4-layer-shell-devel \
  glib2-devel \
  gobject-introspection-devel \
  sassc \
  || true

echo "==> [03] Hyprland & macOS desktop rice installed successfully."
