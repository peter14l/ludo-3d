# ludo-3d (working title)

A 3D Ludo game for Windows, macOS, Linux, Android, iOS and the web, with private cross-platform rooms joined by code or link.

Status: **v0.1.1** — 3D Ludo (classic 2–4 player cross board & 5–6 player hexagonal board), Moody Heirloom Forward+ RTX & Compatibility fallback, private online rooms, live voice relay, webcam squircle preview, and hardware auto-tuning. See [docs/TASKS.md](docs/TASKS.md).

## Install

Download directly from [GitHub Releases](https://github.com/peter14l/ludo-3d/releases/latest), or use your platform's command:

### Linux (universal `curl`)
```sh
curl -fsSL https://raw.githubusercontent.com/peter14l/ludo-3d/main/packaging/install.sh | bash
ludo-3d
```

### Arch Linux (`pacman` / `yay` / `PKGBUILD`)
```sh
# From the included PKGBUILD (before publishing to AUR):
curl -fsSL https://raw.githubusercontent.com/peter14l/ludo-3d/main/packaging/aur/PKGBUILD -o PKGBUILD
makepkg -si

# Once published to AUR:
yay -S ludo-3d-bin
```

### Debian / Ubuntu (`.deb`)
```sh
curl -fsSL -o ludo-3d.deb https://github.com/peter14l/ludo-3d/releases/latest/download/ludo-3d_0.1.1_amd64.deb
sudo dpkg -i ludo-3d.deb
```

### Fedora / RHEL (`.rpm`)
```sh
curl -fsSL -o ludo-3d.rpm https://github.com/peter14l/ludo-3d/releases/latest/download/ludo-3d-0.1.1.x86_64.rpm
sudo rpm -i ludo-3d.rpm
```

### AppImage (any Linux distro)
```sh
curl -fsSL -o Ludo.AppImage https://github.com/peter14l/ludo-3d/releases/latest/download/ludo-linux-x86_64.AppImage
chmod +x Ludo.AppImage && ./Ludo.AppImage
```

### Windows (`winget` / `choco`)
```powershell
# Once submitted to winget-pkgs (manifest in packaging/winget/ludo-3d.yaml):
winget install peter14l.Ludo3D

# Once submitted to Chocolatey (package in packaging/choco/):
choco install ludo-3d
```
Or download `ludo-windows-x86_64.exe` directly from Releases.

### macOS (unsigned `.dmg`)
Download `Ludo-macos-universal.dmg` from Releases, drag to Applications, and allow it in **System Settings → Privacy & Security** (unsigned build).

### Android & iOS
- **Android:** Download the split ABI APK for your device (`arm64-v8a` for most modern phones, `armeabi-v7a` for older 32-bit, `x86_64` for emulators, or `universal`).
- **iOS:** Download `Ludo-ios-unsigned.ipa` (sideload with AltStore / Sideloadly).

### Run from source (RTX / Vulkan desktop)
```sh
prime-run godot --path client
```

## Read in this order
1. [AGENTS.md](AGENTS.md): how to work in this repo (people and coding agents)
2. [docs/BLUEPRINT.md](docs/BLUEPRINT.md): what we are building and how it fits together
3. [docs/RULES.md](docs/RULES.md), [docs/PROTOCOL.md](docs/PROTOCOL.md), [docs/DESIGN.md](docs/DESIGN.md)
4. [docs/WORKFLOW.md](docs/WORKFLOW.md): branches, CI, testing without local builds
5. Your prompt in [docs/prompts](docs/prompts)

## Layout
| Path | Contents |
| --- | --- |
| `client/` | Godot 4.8 project (GDScript) |
| `server/` | Nakama runtime module (TypeScript) |
| `shared/` | Rules test vectors used by both |
| `scripts/` | Repository setup |

## First-time setup
One person runs `scripts/bootstrap-repo.sh` once. See [docs/WORKFLOW.md](docs/WORKFLOW.md).
