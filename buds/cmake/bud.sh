#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="cmake"
pkggit="https://gitlab.kitware.com/cmake/cmake.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "expat" "curl" "libarchive" "libuv" "libxml2")

pkg_build() {
    unset LD_RUN_PATH

    ./bootstrap --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --parallel="$(nproc)" \
        --system-curl \
        --system-expat \
        --system-zlib \
        --system-bzip2 \
        --system-liblzma \
        --system-nghttp2 \
        --system-zstd \
        --system-libarchive \
        --system-libuv \
        --bootstrap-system-libuv \
        --verbose

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
