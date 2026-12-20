#!/usr/bin/env bash
set -euo pipefail

echo "==> [04] calpackOS: Applying system branding, Plymouth initramfs & cleanup..."

# Customize /usr/lib/os-release while preserving Fedora base version fields
if [[ -f /usr/lib/os-release ]]; then
  sed -i \
    -e 's|^NAME=.*|NAME="calpackOS"|' \
    -e 's|^PRETTY_NAME=.*|PRETTY_NAME="calpackOS (Fedora bootc)"|' \
    -e 's|^ID=.*|ID=calpackos|' \
    -e 's|^DEFAULT_HOSTNAME=.*|DEFAULT_HOSTNAME="calpackos"|' \
    -e 's|^LOGO=.*|LOGO=calpackos|' \
    /usr/lib/os-release

  grep -q '^ID_LIKE=' /usr/lib/os-release \
    && sed -i 's|^ID_LIKE=.*|ID_LIKE=fedora|' /usr/lib/os-release \
    || echo 'ID_LIKE=fedora' >> /usr/lib/os-release

  grep -q '^LOGO=' /usr/lib/os-release \
    || echo 'LOGO=calpackos' >> /usr/lib/os-release

  grep -q '^DEFAULT_HOSTNAME=' /usr/lib/os-release \
    || echo 'DEFAULT_HOSTNAME="calpackos"' >> /usr/lib/os-release
fi

ln -sfn ../usr/lib/os-release /etc/os-release

# Ensure branding logo exists in required icon paths
install -Dm644 /usr/share/pixmaps/calpackos.png /usr/share/icons/hicolor/scalable/apps/calpackos.png

# Compile GLib schema overrides & refresh icon caches
glib-compile-schemas /usr/share/glib-2.0/schemas
gtk-update-icon-cache -f /usr/share/icons/hicolor 2>/dev/null || true
gtk-update-icon-cache -f /usr/share/icons/WhiteSur 2>/dev/null || true

# Activate custom calpackOS Plymouth theme via dracut drop-in & rebuild initramfs
if command -v plymouth-set-default-theme >/dev/null 2>&1; then
  plymouth-set-default-theme calpackos
fi

mkdir -p /usr/lib/dracut/dracut.conf.d
cat <<'EOF' > /usr/lib/dracut/dracut.conf.d/50-calpackos-plymouth.conf
add_dracutmodules+=" plymouth "
EOF

KVER="$(ls /usr/lib/modules | sort -V | tail -n 1)"
if [[ -n "${KVER}" && -d "/usr/lib/modules/${KVER}" ]]; then
  echo "==> [04] Rebuilding initramfs for kernel ${KVER} with calpackOS Plymouth theme..."
  env DRACUT_NO_XATTR=1 dracut \
    --no-hostonly \
    --reproducible \
    -vf "/usr/lib/modules/${KVER}/initramfs.img" \
    "${KVER}"
  chmod 0600 "/usr/lib/modules/${KVER}/initramfs.img"
else
  echo "ERROR: Could not detect installed kernel version under /usr/lib/modules." >&2
  exit 1
fi

# Ensure helper binaries in /usr/bin are executable
chmod 0755 \
  /usr/bin/calpackos-session \
  /usr/bin/calpackos-power-menu \
  /usr/bin/calpackos-screenshot \
  /usr/bin/autotiling

# Deep cleanup to minimize OCI image size and satisfy bootc container lint
dnf clean all
rm -rf /var/cache/dnf/* /var/cache/libdnf5/* /var/lib/dnf/repos/* || true
rm -rf /var/roothome/* /var/roothome/.[!.]* 2>/dev/null || true
if [[ -f /tmp/.calpackos-created-roothome ]]; then
  rmdir /var/roothome 2>/dev/null || true
fi
find /etc -name '*.rpmnew' -o -name '*.rpmsave' -delete 2>/dev/null || true
rm -f /var/log/dnf* /var/log/hawkey* || true
rm -rf /var/tmp/* || true
rm -rf /tmp/* /tmp/.[!.]* || true

echo "==> [04] Branding, initramfs & cleanup completed."
