# syntax=docker/dockerfile:1
FROM quay.io/fedora/fedora-bootc:latest

LABEL org.opencontainers.image.title="calpackOS" \
      org.opencontainers.image.description="Ultra-lightweight Fedora bootc OS with macOS Sequoia/Sonoma-inspired Hyprland desktop" \
      org.opencontainers.image.vendor="calpackOS" \
      org.opencontainers.image.licenses="MIT" \
      containers.bootc="1"

# Copy static system configurations and desktop rice directly into image root
COPY system_files/ /

# Ensure official calpackOS logo is present at required brand locations
COPY assets/calpackos.png /usr/share/pixmaps/calpackos.png
COPY assets/calpackos.png /usr/share/icons/hicolor/scalable/apps/calpackos.png

# Copy modular build scripts into temporary directory (removed by 04-branding-cleanup.sh)
COPY build_files/ /tmp/build_files/

# Execute modular build stages cleanly
RUN chmod +x /tmp/build_files/*.sh \
    /usr/bin/calpackos-session \
    /usr/bin/calpackos-power-menu \
    /usr/bin/calpackos-screenshot \
    /usr/bin/autotiling \
 && /tmp/build_files/01-base-minimal.sh \
 && /tmp/build_files/02-dev-apps.sh \
 && /tmp/build_files/03-swayfx-macos.sh \
 && /tmp/build_files/04-branding-cleanup.sh

# Mandatory bootc filesystem & container integrity validation
RUN bootc container lint
