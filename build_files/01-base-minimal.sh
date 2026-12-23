#!/usr/bin/env bash
set -euo pipefail

echo "==> [01] calpackOS (vm-test): Configuring minimal VM base..."

dnf remove -y \
  'cockpit*' 'sssd*' 'cups*' 'abrt*' \
  linux-firmware nvidia-gpu-firmware amd-gpu-firmware intel-gpu-firmware \
  atheros-firmware mt7xxx-firmware 'iwlwifi-*' realtek-firmware brcmfmac-firmware \
  || true

dnf install -y --setopt=install_weak_deps=False --setopt=tsflags=nodocs \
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

systemctl disable wpa_supplicant.service 2>/dev/null || true
systemctl mask wpa_supplicant.service 2>/dev/null || true
systemctl enable iwd.service
systemctl enable NetworkManager.service
systemctl enable bluetooth.service
systemctl enable systemd-oomd.service
systemctl enable greetd.service
systemctl set-default graphical.target

if [[ ! -f /etc/locale.conf ]]; then
  echo 'LANG=en_US.UTF-8' > /etc/locale.conf
fi

if [[ ! -f /etc/vconsole.conf ]]; then
  printf 'KEYMAP=trq\nFONT=eurlatgr\n' > /etc/vconsole.conf
fi
