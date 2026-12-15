#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="yajl"

uny_bdeps=("glibc" "linux-api-headers" "cmake")

pkg_build() {
    sed -i '/GET_TARGET_PROPERTY/,$d' reformatter/CMakeLists.txt verify/CMakeLists.txt
    mkdir -p build
    cd build || exit
    cmake -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" -DCMAKE_C_FLAGS="-fPIC" ..
    make -j"$(nproc)"
    make install
    cd .. || exit

    ####################################################
}
