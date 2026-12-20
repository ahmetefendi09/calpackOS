#!/usr/bin/env bash
set -euo pipefail

echo "==> [03] calpackOS: Building SwayFX & macOS Sequoia/Sonoma rice..."

# Isolate all build caches inside /tmp so bootc image layers stay spotless
export HOME=/tmp/build-home
export CARGO_HOME=/tmp/cargo
export GOPATH=/tmp/go
export GOCACHE=/tmp/go-cache
export XDG_CACHE_HOME=/tmp/cache
# WhiteSur lib-core.sh uses getent passwd "${SUDO_USER:-$(logname || echo "$USER")}"
# under set -eo pipefail; ensure USER/LOGNAME/TERM are set inside container builds.
export USER=root
export LOGNAME=root
export TERM=xterm-256color
export DESKTOP_SESSION=sway
mkdir -p "${HOME}" "${CARGO_HOME}" "${GOPATH}" "${GOCACHE}" "${XDG_CACHE_HOME}" /tmp/src

# Ensure /var/roothome exists temporarily so WhiteSur's `[[ -w /root ]]` check passes
if [[ ! -d /var/roothome ]]; then
  touch /tmp/.calpackos-created-roothome
  mkdir -p -m 0700 /var/roothome
fi

# Install Wayland shell components, GTK runtime libs (preventing autoremove), fonts, and build plugin
dnf install -y --setopt=install_weak_deps=False \
  dnf5-plugins \
  waybar \
  fuzzel \
  SwayNotificationCenter \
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

# Install SwayFX via Fedora COPR (try official swayfx/swayfx, fallback to mochaa/swayfx)
SWAYFX_COPR=""
if dnf copr enable -y swayfx/swayfx; then
  SWAYFX_COPR="swayfx/swayfx"
elif dnf copr enable -y mochaa/swayfx; then
  SWAYFX_COPR="mochaa/swayfx"
else
  echo "ERROR: Unable to enable a SwayFX COPR repository." >&2
  exit 1
fi

dnf install -y --allowerasing --setopt=install_weak_deps=False swayfx

# Optionally install swaylock-effects if provided by COPR; otherwise standard swaylock stays active
dnf install -y --setopt=install_weak_deps=False swaylock-effects 2>/dev/null || true

# Disable COPR after install to keep base updates predictable
dnf copr disable -y "${SWAYFX_COPR}" || true

# Install Symbols Nerd Font Mono for crisp Waybar / SwayNC / Fuzzel glyphs
mkdir -p /usr/share/fonts/nerd-fonts
curl -fsSL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.tar.xz" -o /tmp/nerd-symbols.tar.xz
tar -xf /tmp/nerd-symbols.tar.xz -C /usr/share/fonts/nerd-fonts --wildcards '*.ttf'
rm -f /tmp/nerd-symbols.tar.xz
fc-cache -f

# Build nwg-dock from source and install directly to /usr/bin (bootc rule: avoid /usr/local/bin)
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
  else
    echo "==> [03] Rust nwg-dock build failed on this toolchain; falling back to nwg-piotr/nwg-dock."
  fi
fi

if [[ "${BUILT_DOCK}" -eq 0 ]]; then
  git clone --depth 1 https://github.com/nwg-piotr/nwg-dock.git /tmp/src/nwg-dock-go
  (
    cd /tmp/src/nwg-dock-go
    go build -o /usr/bin/nwg-dock ./
    chmod 0755 /usr/bin/nwg-dock
    mkdir -p /usr/share/nwg-dock
    if [[ -d images ]]; then
      cp -r images /usr/share/nwg-dock/
    fi
    if [[ -d config ]]; then
      cp -r config/* /usr/share/nwg-dock/ || true
    fi
  )
fi

# Install WhiteSur GTK theme (macOS traffic-light buttons + rounded dark libadwaita)
git clone --depth 1 https://github.com/vinceliuice/WhiteSur-gtk-theme.git /tmp/src/WhiteSur-gtk-theme
(
  cd /tmp/src/WhiteSur-gtk-theme
  ./install.sh --silent-mode -d /usr/share/themes -c dark -o normal --round || {
    cat /tmp/WhiteSur.lock/error_log.txt >&2 2>/dev/null || true
    exit 1
  }
)

# Copy WhiteSur GTK4/libadwaita assets (including macOS traffic-light windows-assets) to /etc/skel
if [[ -d /usr/share/themes/WhiteSur-Dark/gtk-4.0 ]]; then
  mkdir -p /etc/skel/.config/gtk-4.0
  cp -rf /usr/share/themes/WhiteSur-Dark/gtk-4.0/{gtk.css,gtk-dark.css,assets,windows-assets} /etc/skel/.config/gtk-4.0/ || true
fi

# Install WhiteSur icon theme
git clone --depth 1 https://github.com/vinceliuice/WhiteSur-icon-theme.git /tmp/src/WhiteSur-icon-theme
(
  cd /tmp/src/WhiteSur-icon-theme
  ./install.sh -d /usr/share/icons
)

# Install WhiteSur cursor theme
git clone --depth 1 https://github.com/vinceliuice/WhiteSur-cursors.git /tmp/src/WhiteSur-cursors
mkdir -p /usr/share/icons/WhiteSur-cursors
cp -rf /tmp/src/WhiteSur-cursors/dist/* /usr/share/icons/WhiteSur-cursors/

# Remove temporary GUI build headers WITHOUT autoremoving runtime GTK/layer-shell libraries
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

echo "==> [03] SwayFX & macOS desktop rice installed successfully."
