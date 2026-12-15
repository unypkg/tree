#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="ninja"

uny_bdeps=("glibc" "linux-api-headers" "python" "re2c")

pkg_build() {
    python3 configure.py --bootstrap

    #./ninja ninja_test
    #./ninja_test --gtest_filter=-SubprocessTest.SetWithLots

    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"/bin
    install -vm755 ninja /uny/pkg/"$pkgname"/"$pkgver"/bin/

    ####################################################
}
