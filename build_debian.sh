typst_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

if [ -z "$typst_VERSION" ] || [ -z "$BUILD_VERSION" ]; then
    echo "Usage: $0 <typst_version> <build_version> [architecture]"
    echo "Example: $0 0.15.1 1 arm64"
    echo "Example: $0 0.15.1 1 all    # Build for all architectures"
    echo "Supported architectures: amd64, arm64, armhf, riscv64, all"
    exit 1
fi

# Upstream tags carry a "v" prefix (e.g. v0.15.1); the asset names don't
# carry the version, only the Rust target triple.
UPSTREAM_URL="https://github.com/typst/typst/releases/download/v${typst_VERSION}"

# Map a Debian architecture to upstream's asset name. amd64, arm64 and armhf
# are statically linked musl binaries (armv7 "musleabi": soft-float calling
# convention, VFPv3 instructions, which is fine for a static binary on armhf).
# riscv64 is only published as a glibc build.
get_typst_asset() {
    local arch=$1
    case "$arch" in
        "amd64")   echo "typst-x86_64-unknown-linux-musl" ;;
        "arm64")   echo "typst-aarch64-unknown-linux-musl" ;;
        "armhf")   echo "typst-armv7-unknown-linux-musleabi" ;;
        "riscv64") echo "typst-riscv64gc-unknown-linux-gnu" ;;
        *)         echo "" ;;
    esac
}

# Every build needs ca-certificates: typst downloads @preview packages from
# packages.typst.org over TLS (vendored OpenSSL, system CA store). riscv64 is
# the only dynamically linked binary (GLIBC_2.39: trixie/noble and later).
get_depends() {
    local arch=$1
    case "$arch" in
        "riscv64") echo "libc6 (>= 2.39), libgcc-s1, ca-certificates" ;;
        *)         echo "ca-certificates" ;;
    esac
}

# The tarball holds a typst-<target>/ directory with typst, LICENSE, NOTICE
# and README.md.
download_release() {
    local asset=$1

    rm -rf "$asset" || true
    rm -f "${asset}.tar.xz" || true

    if ! wget -q "${UPSTREAM_URL}/${asset}.tar.xz"; then
        echo "❌ Failed to download ${asset}.tar.xz"
        return 1
    fi

    if ! tar -xf "${asset}.tar.xz"; then
        echo "❌ Failed to extract ${asset}.tar.xz"
        return 1
    fi
    rm -f "${asset}.tar.xz"

    if [ ! -f "$asset/typst" ] || [ ! -f "$asset/NOTICE" ]; then
        echo "❌ Unexpected tarball layout for $asset (missing typst or NOTICE)"
        return 1
    fi
    chmod +x "$asset/typst"
}

# Shell completions come from running typst, and they are the same for every
# architecture, so they are generated once with the binary that runs on this
# machine (the arm64 binary can't run in the amd64 build image).
generate_completions() {
    local native_arch native_asset

    case "$(uname -m)" in
        x86_64)        native_arch=amd64 ;;
        aarch64|arm64) native_arch=arm64 ;;
        *) echo "❌ No typst binary runs on $(uname -m) to generate completions"; return 1 ;;
    esac
    native_asset=$(get_typst_asset "$native_arch")

    if ! download_release "$native_asset"; then
        echo "❌ Failed to download typst to generate completions"
        return 1
    fi

    rm -rf completions
    if ! sh debian/gen-completions.sh "$native_asset/typst" completions; then
        echo "❌ Failed to generate shell completions"
        return 1
    fi
    rm -rf "$native_asset"
}

# Function to build for a specific architecture
build_architecture() {
    local build_arch=$1
    local typst_asset depends

    typst_asset=$(get_typst_asset "$build_arch")
    if [ -z "$typst_asset" ]; then
        echo "❌ Unsupported architecture: $build_arch"
        echo "Supported architectures: amd64, arm64, armhf, riscv64"
        return 1
    fi
    depends=$(get_depends "$build_arch")

    echo "Building for architecture: $build_arch using ${typst_asset}.tar.xz"

    if ! download_release "$typst_asset"; then
        echo "❌ Failed to prepare typst binary for $build_arch"
        return 1
    fi

    # One package for every suite: upstream ships one binary per architecture,
    # so only the old ~<suite> version suffix ever differed. The fixed ~griffo
    # keeps it below the distro's own build of the same version.
    FULL_VERSION="$typst_VERSION-${BUILD_VERSION}~griffo_${build_arch}"
    echo "  Building $FULL_VERSION"

    if ! docker build . -t "typst-$build_arch" \
        --build-arg typst_VERSION="$typst_VERSION" \
        --build-arg BUILD_VERSION="$BUILD_VERSION" \
        --build-arg FULL_VERSION="$FULL_VERSION" \
        --build-arg ARCH="$build_arch" \
        --build-arg DEPENDS="$depends" \
        --build-arg TYPST_RELEASE="$typst_asset"; then
        echo "❌ Failed to build Docker image for $build_arch"
        return 1
    fi

    id="$(docker create "typst-$build_arch")"
    if ! docker cp "$id:/typst_$FULL_VERSION.deb" - > "./typst_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb package for $build_arch"
        return 1
    fi
    docker rm "$id" >/dev/null || true

    if ! tar -xf "./typst_$FULL_VERSION.deb"; then
        echo "❌ Failed to extract .deb contents for $build_arch"
        return 1
    fi

    # Clean up extracted directory
    rm -rf "$typst_asset" || true

    echo "✅ Successfully built for $build_arch"
    return 0
}

if ! generate_completions; then
    exit 1
fi

# Main build logic
if [ "$ARCH" = "all" ]; then
    echo "🚀 Building typst $typst_VERSION-$BUILD_VERSION for all supported architectures..."
    echo ""

    # All supported architectures
    ARCHITECTURES=("amd64" "arm64" "armhf" "riscv64")

    for build_arch in "${ARCHITECTURES[@]}"; do
        echo "==========================================="
        echo "Building for architecture: $build_arch"
        echo "==========================================="

        if ! build_architecture "$build_arch"; then
            echo "❌ Failed to build for $build_arch"
            exit 1
        fi

        echo ""
    done

    echo "🎉 All architectures built successfully!"
    echo "Generated packages:"
    ls -la typst_*.deb
else
    # Build for single architecture
    if ! build_architecture "$ARCH"; then
        exit 1
    fi
fi

rm -rf completions
