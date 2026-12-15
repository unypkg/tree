#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="abseil-cpp"

uny_bdeps=("glibc" "linux-api-headers" "cmake")

pkg_build() {
    cmake \
        -DBUILD_TESTING=OFF \
        -DABSL_PROPAGATE_CXX_STD=ON \
        -DCMAKE_CXX_STANDARD=17 \
        -DBUILD_SHARED_LIBS=OFF \
        -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" \
        .

    cmake --build . -j"$(nproc)"
    cmake --build . --target install

    ####################################################
}
