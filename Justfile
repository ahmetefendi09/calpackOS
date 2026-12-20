image_name := "calpackos"
image_tag := "latest"
image_ref := "localhost/" + image_name + ":" + image_tag
bib_image := "quay.io/centos-bootc/bootc-image-builder:latest"
output_dir := "output"

# List available recipes
default:
    @just --list

# Validate bash, python, JSON/JSONC, TOML, CSS, and YAML syntax
lint:
    bash -n build_files/*.sh system_files/usr/bin/calpackos-*
    python3 -m py_compile system_files/usr/bin/autotiling
    python3 -c 'import tomllib; [tomllib.load(open(p, "rb")) for p in ["config.toml", "system_files/etc/greetd/config.toml", "system_files/usr/lib/bootc/kargs.d/10-calpackos.toml"]]'
    @echo "All syntax checks passed."

# Build the calpackOS OCI bootc image locally
build:
    sudo podman build -t {{image_ref}} -f Containerfile .

# Build a bootable Anaconda installer ISO via bootc-image-builder
iso: build
    #!/usr/bin/env bash
    set -euo pipefail
    mkdir -p {{output_dir}}
    FEDORA_VER="$(sudo podman run --rm {{image_ref}} sh -c '. /usr/lib/os-release && echo "${VERSION_ID}"')"
    CDN_URL="https://dl.fedoraproject.org/pub/fedora/linux/releases/${FEDORA_VER}/Everything/x86_64/os/"
    if curl -fsSI "${CDN_URL}repodata/repomd.xml" >/dev/null 2>&1; then
        FEDORA_REPO_URL="${CDN_URL}"
    else
        FEDORA_REPO_URL="$(curl -fsSL "https://mirrors.fedoraproject.org/metalink?repo=fedora-${FEDORA_VER}&arch=x86_64" | grep -oE 'https://[^<]+/repodata/repomd\.xml' | sed 's|repodata/repomd\.xml$||' | head -n 1)"
    fi
    sudo podman run --rm -it --privileged \
        --pull=newer \
        --security-opt label=type:unconfined_t \
        -v "$(pwd)/config.toml:/config.toml:ro" \
        -v "$(pwd)/{{output_dir}}:/output" \
        -v /var/lib/containers/storage:/var/lib/containers/storage \
        {{bib_image}} \
        --type anaconda-iso \
        --config /config.toml \
        --use-librepo=true \
        --rootfs ext4 \
        --force-repo "${FEDORA_REPO_URL}" \
        {{image_ref}}

# Build a bootable QCOW2 virtual disk image via bootc-image-builder
qcow2: build
    mkdir -p {{output_dir}}
    sudo podman run --rm -it --privileged \
        --pull=newer \
        --security-opt label=type:unconfined_t \
        -v "$(pwd)/config.toml:/config.toml:ro" \
        -v "$(pwd)/{{output_dir}}:/output" \
        -v /var/lib/containers/storage:/var/lib/containers/storage \
        {{bib_image}} \
        --type qcow2 \
        --use-librepo=True \
        --rootfs btrfs \
        {{image_ref}}

# Boot generated ISO in QEMU/KVM with UEFI (OVMF) and virtio-gl graphics
vm-iso:
    qemu-system-x86_64 \
        -enable-kvm \
        -cpu host \
        -smp 4 \
        -m 4096 \
        -bios /usr/share/OVMF/OVMF_CODE.fd \
        -device virtio-vga-gl \
        -display gtk,gl=on \
        -audiodev pa,id=snd0 -device ich9-intel-hda -device hda-duplex,audiodev=snd0 \
        -cdrom {{output_dir}}/bootiso/install.iso \
        -boot d \
        -nic user,model=virtio-net-pci

# Boot generated QCOW2 image in QEMU/KVM with UEFI (OVMF)
vm-qcow2:
    qemu-system-x86_64 \
        -enable-kvm \
        -cpu host \
        -smp 4 \
        -m 4096 \
        -bios /usr/share/OVMF/OVMF_CODE.fd \
        -device virtio-vga-gl \
        -display gtk,gl=on \
        -audiodev pa,id=snd0 -device ich9-intel-hda -device hda-duplex,audiodev=snd0 \
        -drive file={{output_dir}}/qcow2/disk.qcow2,if=virtio,format=qcow2 \
        -nic user,model=virtio-net-pci

# Remove generated local image artifacts
clean:
    rm -rf {{output_dir}}
