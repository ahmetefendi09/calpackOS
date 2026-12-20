#!/usr/bin/env bash
set -euo pipefail

echo "==> [01] calpackOS: Configuring ultra-minimal base system..."

# Remove unwanted enterprise/server bloat if present in the base image
dnf remove -y \
  'cockpit*' \
  'sssd*' \
  'cups*' \
  'abrt*' \
  || true

# Install minimal hardware support, networking (iwd), Bluetooth, PipeWire,
# greetd + tuigreet, portals, polkit, zram, oomd, locales, and Plymouth
dnf install -y --setopt=install_weak_deps=False \
  linux-firmware \
  mesa-dri-drivers \
  mesa-vulkan-drivers \
  vulkan-loader \
  xorg-x11-server-Xwayland \
  NetworkManager \
  NetworkManager-wifi \
  NetworkManager-tui \
  iwd \
  bluez \
  bluez-tools \
  blueman \
  pipewire \
  pipewire-alsa \
  pipewire-pulseaudio \
  pipewire-utils \
  wireplumber \
  pavucontrol \
  pamixer \
  greetd \
  tuigreet \
  zram-generator \
  zram-generator-defaults \
  systemd-oomd-defaults \
  xdg-desktop-portal \
  xdg-desktop-portal-wlr \
  xdg-desktop-portal-gtk \
  polkit \
  lxqt-policykit \
  glibc-langpack-tr \
  glibc-langpack-en \
  plymouth \
  plymouth-system-theme \
  plymouth-plugin-script \
  dracut \
  dconf \
  gsettings-desktop-schemas \
  libnotify \
  upower \
  udisks2 \
  btrfs-progs \
  e2fsprogs \
  xfsprogs \
  dosfstools \
  sudo \
  which \
  findutils \
  procps-ng \
  ncurses \
  util-linux

# Switch Wi-Fi backend exclusively to iwd
systemctl disable wpa_supplicant.service 2>/dev/null || true
systemctl mask wpa_supplicant.service 2>/dev/null || true
systemctl enable iwd.service
systemctl enable NetworkManager.service

# Enable Bluetooth, memory protection, and minimal display manager
systemctl enable bluetooth.service
systemctl enable systemd-oomd.service
systemctl enable greetd.service
systemctl set-default graphical.target

# Ensure system locale supports UTF-8 English & Turkish cleanly
if [[ ! -f /etc/locale.conf ]]; then
  echo 'LANG=en_US.UTF-8' > /etc/locale.conf
fi

# Configure default console keyboard layout (Turkish Q)
if [[ ! -f /etc/vconsole.conf ]]; then
  printf 'KEYMAP=trq\nFONT=eurlatgr\n' > /etc/vconsole.conf
fi

echo "==> [01] Base system configured successfully."
