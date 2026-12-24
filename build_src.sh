#!/bin/bash
set -euo pipefail

typst_VERSION=$1
BUILD_VERSION=$2

if [ -z "$typst_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <typst_version> <build_version>"
    echo "Example: $0 0.15.1 1"
    exit 1
fi

PACKAGE_NAME="typst"
ORIG_TARBALL="${PACKAGE_NAME}_${typst_VERSION}.orig.tar.gz"
BUILD_DIR="${PACKAGE_NAME}-${typst_VERSION}"
# GitHub archives of typst/typst extract as typst-<version>/ (the "v" of the
# tag is dropped), which is already the Debian source tree name.

echo "Creating the source package for typst ${typst_VERSION}-${BUILD_VERSION}..."

# A rebuild of an upstream version already released here (a +N build bump)
# must ship the very same orig tarball: the pool holds one per upstream
# version and reprepro refuses a different one, and nothing guarantees the
# archive download is byte-identical next time. Reuse the earlier release's copy.
if [ ! -f "$ORIG_TARBALL" ]; then
    for ((b = BUILD_VERSION - 1; b >= 1; b--)); do
        if wget -q "https://github.com/dariogriffo/typst-debian/releases/download/${typst_VERSION}%2B${b}/${ORIG_TARBALL}" -O "$ORIG_TARBALL"; then
            echo "  Reusing $ORIG_TARBALL from release ${typst_VERSION}+${b}"
            break
        fi
        rm -f "$ORIG_TARBALL"
    done
fi

# Download upstream source tarball (shared .orig.tar.gz across all distributions).
# Upstream tags carry a "v" prefix (v0.15.1). The tarball is used byte-for-byte as
# published by GitHub, so repeated runs produce an identical .orig.tar.gz.
if [ ! -f "$ORIG_TARBALL" ]; then
    echo "Downloading upstream source from GitHub..."
    wget -q "https://github.com/typst/typst/archive/refs/tags/v${typst_VERSION}.tar.gz" -O "$ORIG_TARBALL"
    echo "  Downloaded $ORIG_TARBALL"
else
    echo "  Using existing $ORIG_TARBALL"
fi

build_source_package() {
    local FULL_VERSION="${typst_VERSION}-${BUILD_VERSION}~griffo"

    echo "  Building source package ${FULL_VERSION}..."

    # Clean and recreate build directory from orig tarball
    rm -rf "$BUILD_DIR"
    tar -xf "$ORIG_TARBALL"
    if [ ! -d "$BUILD_DIR" ]; then
        echo "Unexpected orig tarball layout (no $BUILD_DIR/)"
        exit 1
    fi

    # Copy Debian packaging directory
    cp -r debian "$BUILD_DIR/"

    # Generate the changelog (overwrites placeholder)
    cat > "$BUILD_DIR/debian/changelog" << EOFC
typst (${FULL_VERSION}) stable; urgency=medium

  * New upstream release ${typst_VERSION}.

 -- Dario Griffo <dariogriffo@gmail.com>  $(date -R)
EOFC

    # Build source package (.dsc + .debian.tar.xz); reuses existing .orig.tar.gz
    dpkg-source -b "$BUILD_DIR"

    rm -rf "$BUILD_DIR"
    echo "    ${FULL_VERSION}"
}

echo ""
# One source package for every suite, as with the binaries (see build_debian.sh).
build_source_package

echo ""
echo "Source packages created successfully!"
echo ""
echo "Generated files:"
ls -la "${PACKAGE_NAME}_"*.dsc "${PACKAGE_NAME}_"*.orig.tar.gz "${PACKAGE_NAME}_"*.debian.tar.xz 2>/dev/null || true
