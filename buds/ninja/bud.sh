#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="ninja"
pkggit="https://github.com/ninja-build/ninja.git refs/tags/*"
tag_filter="v[0-9.]*$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "python" "re2c")

pkg_build() {
    unset LD_RUN_PATH

    python3 configure.py --bootstrap

    #./ninja ninja_test
    #./ninja_test --gtest_filter=-SubprocessTest.SetWithLots

    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"/bin
    install -vm755 ninja /uny/pkg/"$pkgname"/"$pkgver"/bin/

    ####################################################
}
