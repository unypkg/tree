#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="re2"

uny_bdeps=("glibc" "linux-api-headers" "abseil-cpp" "cmake" "pcre2" "python")

pkg_build() {
    cmake \
        -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" \
        -DRE2_BUILD_TESTING=OFF \
        -DRE2_USE_ICU=OFF \
        -DBUILD_SHARED_LIBS=OFF \
        -DUSEPCRE=ON \
        .

    make -j"$(nproc)"

    make install

    ####################################################
}
