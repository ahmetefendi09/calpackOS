# calpackOS

Fedora **bootc** tabanlı, ultra hafif, **SwayFX** ile macOS Sequoia/Sonoma estetiğine sahip immutable işletim sistemi.

## Özellikler
- **Taban:** `quay.io/fedora/fedora-bootc:latest` + `bootc container lint`
- **Hafif Sistem:** `install_weak_deps=False`, `NetworkManager` + `iwd`, `PipeWire` + `WirePlumber`, `greetd` + `tuigreet`, `zram-generator`, `systemd-oomd`
- **Masaüstü (macOS Rice):** SwayFX (yuvarlatılmış köşeler, blur, gölgeler), WhiteSur GTK/ikon/imleç teması, Waybar üst menü çubuğu, `nwg-dock` alt dock, SwayNC Denetim Merkezi, Fuzzel Spotlight (`Super+Space`)
- **Uygulamalar:** Firefox (gizlilik politikalarıyla), Kitty, Nautilus + Sushi (Quick Look), VSCodium (Wayland native), Flatpak (ilk açılışta Flathub aktif)
- **Geliştirici Araçları:** Git, `gh`, Python 3, C/C++ (GCC/Clang/CMake/Ninja/GDB), Java OpenJDK, Rust/Cargo/`rust-analyzer`
- **Markalama:** `assets/calpackos.png`, özel Plymouth boot teması, Fastfetch Kitty görsel protokolü, özel macOS dalgalı duvar kağıdı (`2560x1440`)

## GitHub Actions ile İlk ISO Üretimi
```bash
cd /home/ahmetefendi/Projeler/calpackOS
git init
git add .
git commit -m "feat: initial calpackOS fedora-bootc repository"
git branch -M main
git remote add origin https://github.com/<KULLANICI_ADIN>/calpackOS.git
git push -u origin main
```
Ardından GitHub deposunda **Actions → Build calpackOS → Run workflow** (`build_iso: true`) seçeneğini çalıştırarak `.iso` artifact'ini indirebilirsiniz.

## Yerel Derleme ve QEMU/KVM Testi
```bash
just lint      # Betik ve config sözdizimi doğrulaması
just build     # Yerel OCI imajını podman ile derle
just iso       # bootc-image-builder ile bootable ISO üret
just qcow2     # bootc-image-builder ile QCOW2 disk üret
just vm-iso    # ISO'yu QEMU/KVM UEFI içinde başlat
just vm-qcow2  # QCOW2 imajını QEMU/KVM UEFI içinde başlat
```
