#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="zstd"

uny_bdeps=("glibc" "linux-api-headers" "zlib" "xz")

pkg_build() {
    make prefix=/uny/pkg/"$pkgname"/"$pkgver" -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make check -j"$(nproc)"
    fi
    make prefix=/uny/pkg/"$pkgname"/"$pkgver" install
}
