<div align="center">

# Typst

**A markup-based typesetting system that is powerful and easy to learn.**

![GitHub Release](https://img.shields.io/github/v/release/typst/typst?display_name=tag)
![GitHub License](https://img.shields.io/github/license/typst/typst)

</div>

## About

Typst is a typesetting system for scientific and technical writing: a
lightweight markup language with built-in math, bibliographies and
cross-references, plus a scripting language for templates and functions.

    typst compile paper.typ          # writes paper.pdf
    typst watch paper.typ --open     # recompile on every save
    typst init @preview/<template>   # start from a Typst Universe template

Packages and templates from Typst Universe (`@preview/...`) are downloaded
from packages.typst.org on first use and cached under `~/.cache/typst`.
`typst fonts` lists the fonts it finds; system fonts and a few embedded
defaults are used. Bash, zsh and fish completions are included.

## Updates

Updates come through apt. Upstream's release binaries include
`typst update`, a self-updater that downloads the newest release from
GitHub and replaces the running executable. This package installs typst
as `/usr/bin/typst` owned by root, so as a normal user `typst update`
fails with "Permission denied" and leaves the packaged binary untouched;
running it with sudo would overwrite a file dpkg manages until the next
`apt upgrade` puts the packaged binary back. Leave it unused.

## Links

- Documentation: https://typst.app/docs/
- Source: https://github.com/typst/typst
- Packaging: https://github.com/dariogriffo/typst-debian
