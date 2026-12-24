![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/dariogriffo/typst-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/dariogriffo/typst-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/typst-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/typst-debian)

<h1>
   <p align="center">
     <a href="https://www.debian.org/"><img src="https://github.com/dariogriffo/typst-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104" style="margin-left: 20px"></a>
     <br>Typst for Debian
   </p>
</h1>
<p align="center">
 Typst is a markup-based typesetting system for scientific and technical writing: write plain-text .typ files and compile them to PDF, PNG, SVG or HTML.
</p>

# Typst for Debian

This repository contains build scripts to produce the _unofficial_ Debian packages
(.deb) for [Typst](https://github.com/typst/typst/) hosted at [deb.griffo.io](https://deb.griffo.io)

Currently supported distros are:
- Debian Bookworm (v12), Trixie (v13), Forky (v14), Sid
- Ubuntu Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking (26.10)

Supported architectures (every Linux build upstream publishes):
- amd64 (x86_64), arm64 (aarch64), armhf (ARMv7), riscv64

amd64, arm64 and armhf are upstream's statically linked musl binaries, so they
run on every suite. The armhf package carries upstream's
`armv7-unknown-linux-musleabi` build (soft-float calling convention, VFPv3
instructions), which runs fine on armhf because nothing is linked against it.
riscv64 is upstream's glibc build and needs glibc 2.39, so it is only in
Trixie, Forky, Sid, Noble and later (not Bookworm or Jammy). Which
architectures each suite actually carries is up to the distribution.
Upstream publishes no i386 build.

The only dependency is `ca-certificates`: typst downloads `@preview`
packages and templates from packages.typst.org over TLS using the system CA
store. `xdg-utils` is suggested for `typst watch --open`.

One package per architecture is built and shared by every suite
(`typst_<version>-<build>~griffo_<arch>.deb`). Bash, zsh and fish completions
are generated with `typst completions`. Upstream's release binaries carry no
man pages (they are only produced when compiling from source with
`GEN_ARTIFACTS`), so none are shipped.

Debian and Ubuntu do not package the typst CLI (only Haskell libraries named
`libghc-typst-*` used by pandoc), so nothing in the archives conflicts with
`/usr/bin/typst`.

### Updates come through apt

Upstream builds its release binaries with the `self-update` feature, so
`typst update` exists. It downloads the newest release from GitHub and
replaces the running executable. That is a compile-time switch with no
runtime off switch, and this package ships upstream's binary as published
rather than rebuilding it to remove the command. `/usr/bin/typst` is owned by
root, so `typst update` as a normal user fails with "Permission denied"
and leaves the packaged binary untouched (it does leave a backup copy of
itself under `~/.local/state/typst`, which you can delete); with sudo it would overwrite a file dpkg manages until the next
`apt upgrade` puts the packaged binary back. Leave it unused.

This is an unofficial community project to provide a package that's easy to
install on Debian. If you're looking for the Typst source code, see
[typst](https://github.com/typst/typst/).

## Install/Update

📖 **Step-by-step install guide:** [Debian](https://deb.griffo.io/install-latest-typst-in-debian.html) · [Ubuntu](https://deb.griffo.io/install-latest-typst-in-ubuntu.html)

### The Debian way

> ⚠️ **apt access requires a yearly subscription**
> ([deb.griffo.io](https://deb.griffo.io)). To use this tool for free, download
> the .deb from the [Releases](https://github.com/dariogriffo/typst-debian/releases) page
> and install it manually (see below).

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install -y typst
```

### Manual Installation

1. Download the .deb package for your architecture from
   the [Releases](https://github.com/dariogriffo/typst-debian/releases) page.
2. Install the downloaded .deb package.

```sh
sudo apt install ./<filename>.deb
```
## Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Building

### Build for single architecture
```sh
./build.sh <typst_version> <build_version> <architecture>
# Example: ./build.sh 0.15.1 1 arm64
```

### Build for all architectures
```sh
./build.sh <typst_version> <build_version> all
# Example: ./build.sh 0.15.1 1 all
```

## Roadmap

- [x] Produce a .deb package on GitHub Releases
- [x] Set up a debian mirror for easier updates
- [x] Multi-architecture support (amd64, arm64, armhf, riscv64)

## Disclaimer

- This repo is not open for issues related to Typst. This repo is only for _unofficial_ Debian packaging.
