#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="zstd"
pkggit="https://github.com/facebook/zstd.git refs/tags/v[0-9.]*"
tag_filter="v[0-9]+(\.[0-9]+)+$"
gitdepth="--depth=1"

UNY_BDEPS=("glibc" "linux-api-headers" "zlib" "xz")

pkg_build() {
    make prefix=/uny/pkg/"$pkgname"/"$pkgver" -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make check -j"$(nproc)"
    fi
    make prefix=/uny/pkg/"$pkgname"/"$pkgver" install
}
