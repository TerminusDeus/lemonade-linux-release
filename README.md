<h1 align="center">
  <img align="top" width="44" src="https://raw.githubusercontent.com/TerminusDeus/lemonade-linux-release/refs/heads/main/assets/logo44.png">
  <span>Lemonade Linux Releases</span>
</h1>


<p align="center">
  <a href="https://github.com/TerminusDeus/lemonade-linux-release/releases/latest" target="_blank"><img alt="release" src="https://img.shields.io/github/v/release/TerminusDeus/lemonade-linux-release?label=release&labelColor=%231e1e2e&color=%2300D4AA"></a>
  <span> </span>
  <a href="https://github.com/TerminusDeus/lemonade-linux-release/actions/workflows/release.yml" target="_blank"><img alt="build" src="https://img.shields.io/github/actions/workflow/status/TerminusDeus/lemonade-linux-release/release.yml?branch=main&labelColor=%231e1e2e&color=%2300D4AA"></a>
  <span> </span>
  <a href="https://flatpak.org/" target="_blank"><img alt="Flatpak" src="https://img.shields.io/badge/Flatpak-bundle-4A90D9?logo=flatpak&logoColor=white"></a>
  <span> </span>
  <a href="https://pkgforge-dev.github.io/Anylinux-AppImages/" target="_blank"><img alt="AnyLinux" src="https://img.shields.io/badge/AnyLinux-compatible-green?logo=linux&logoColor=white"></a>
</p>

## Overview

GitHub Action to track the latest **Lemonade** (`https://lemonade-server.ai`) Linux `x86_64` release, publish a primary `.flatpak` bundle as `ai.lemonade_server.Lemonade-<VERSION>-x86_64.flatpak`, and publish a secondary **AnyLinux AppImage** as `Lemonade-<VERSION>-x86_64.AppImage` using [`quick-sharun`](https://github.com/pkgforge-dev/Anylinux-AppImages) + `uruntime`.

## Why?

Lemonade on Linux:
- ❌ Does not publish standalone `.flatpak` bundles or AppImage assets on its GitHub releases
- ❌ Its Flatpak remote (`https://lemonade-sdk.github.io/flatpak/lemonade.flatpakrepo`) can lag behind the latest upstream GitHub release
- ✅ Publishes Flatpak build definitions and Linux `x86_64` source for every release

This action solves that by:
- Resolving the latest version from `https://api.github.com/repos/lemonade-sdk/lemonade/releases/latest` and stripping the leading `v`
- Checking both `gh release view "v<VERSION>"` and `gh release view "<VERSION>"` first so an existing release is never rebuilt
- Validating the upstream source archive and lockfile endpoints before building
- Checking the upstream Flatpak remote and index endpoints, then exporting a `.flatpak` bundle from the remote when it already serves the requested version
- Automatically falling back to `flatpak-builder` from `lemonade-sdk/flatpak` sources when the remote is unreachable or stale, updating the manifest to the latest upstream tag/commit and regenerating the offline Node/Cargo source manifests
- Building a secondary **AnyLinux AppImage** of the full Lemonade desktop application (Tauri/WebKitGTK GUI, tray, local server, and CLI) from the matching Flatpak payload with `quick-sharun` (`DEPLOY_OPENGL=1`, `DEPLOY_VULKAN=1`)
- Generating SHA256 checksums and publishing both artifacts with human-readable sizes in a GitHub Release

## Available Downloads

Each release includes:
- **Primary Flatpak bundle**: `ai.lemonade_server.Lemonade-<VERSION>-x86_64.flatpak`
- **Flatpak SHA256 checksum**: `ai.lemonade_server.Lemonade-<VERSION>-x86_64.flatpak.sha256`
- **Secondary AnyLinux AppImage**: `Lemonade-<VERSION>-x86_64.AppImage`
- **AppImage SHA256 checksum**: `Lemonade-<VERSION>-x86_64.AppImage.sha256`

> Only Linux `x86_64` is supported. ARM64 and 32-bit builds are not published.

Verify a download with:

```bash
sha256sum -c ai.lemonade_server.Lemonade-<VERSION>-x86_64.flatpak.sha256
sha256sum -c Lemonade-<VERSION>-x86_64.AppImage.sha256
```

## Install and Update

### Flatpak bundle (primary)

Install and update the Flatpak bundle with `eget-fp`:

```bash
# Install from this release repository
eget-fp install TerminusDeus/lemonade-linux-release

# Upstream Flatpak alternative
eget-fp install lemonade-sdk/flatpak

# Update
eget-fp install lemonade.flatpak
```

Or install a downloaded bundle manually:

```bash
flatpak install --user ./ai.lemonade_server.Lemonade-<VERSION>-x86_64.flatpak
flatpak run ai.lemonade_server.Lemonade
```

You can also install directly from the upstream Flatpak remote:

```bash
flatpak remote-add --user --if-not-exists lemonade https://lemonade-sdk.github.io/flatpak/lemonade.flatpakrepo
flatpak install --user lemonade ai.lemonade_server.Lemonade
```

### AnyLinux AppImage (secondary)

The secondary AppImage packages the full Lemonade desktop application — the AI Model Manager GUI (`lemonade-app`, Tauri/WebKitGTK), system tray (`lemonade-tray`), local `lemond` server, and `lemonade` CLI — built from the matching Flatpak payload. It provides the same GUI, GPU/NPU acceleration, and model management features as the Flatpak.

#### Install with `bin`

Install the latest Lemonade AppImage using [`bin`](https://github.com/marcosnils/bin):

```bash
# Install bin
curl -fsSL https://marcosnils.github.io/bin/install.sh | sh

# Install Lemonade
bin install -a https://github.com/TerminusDeus/lemonade-linux-release

# Update Lemonade
bin update lemonade.appimage
```

#### Install and auto-update with Gear Lever

Add the AppImage in [Gear Lever](https://github.com/mijorus/gearlever) and configure the wildcard update URL:

```text
https://github.com/TerminusDeus/lemonade-linux-release/releases/download/*/Lemonade-*-x86_64.AppImage
```

Gear Lever will resolve the wildcard against the latest GitHub release and offer updates automatically.

#### Manual AppImage install

Download the latest AppImage from the [releases page](https://github.com/TerminusDeus/lemonade-linux-release/releases/latest), verify its checksum, make it executable, and run it:

```bash
chmod +x Lemonade-<VERSION>-x86_64.AppImage
./Lemonade-<VERSION>-x86_64.AppImage
```

This launches the full desktop GUI and starts the local `lemond` server on `http://127.0.0.1:13305`. You can also invoke bundled CLI tools directly:

```bash
./Lemonade-<VERSION>-x86_64.AppImage lemonade --version
```

## Linux Runtime Notes

- The Flatpak bundle is exported from the upstream `ai.lemonade_server.Lemonade` app (or built from `lemonade-sdk/flatpak` sources when the remote is stale).
- The AppImage is built from the matching Flatpak desktop payload with [`quick-sharun`](https://github.com/pkgforge-dev/Anylinux-AppImages) and uses `sharun` + the zero-dependency **`uruntime`** runtime, so it has **zero `libfuse2` or host `glibc` dependencies**.
- Required runtime libraries (including WebKitGTK, GTK, GStreamer, OpenGL/Mesa, and Vulkan support) are bundled in the AppImage.
- `uruntime` supports both FUSE mounting and an extract-and-run fallback, so the AppImage works even in environments without FUSE.
- The AppImage is `x86_64` only; ARM64 and 32-bit builds are not supported.

## 📅 Release Status
- **⏳ Last Released On**: 2026-12-30 19:53:24 UTC
- **🔄 Last Run**: 2026-12-31 14:13:13 UTC
