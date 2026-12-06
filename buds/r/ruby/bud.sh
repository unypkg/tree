#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="ruby"
pkggit="https://github.com/ruby/ruby.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "libyaml" "openssl" "libffi")

pkg_build() {
    unset LD_RUN_PATH

    ./autogen.sh

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-shared \
        --without-baseruby \
        --without-valgrind \
        ac_cv_func_qsort_r=no \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/ruby

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" -k check
    fi
    make -j"$(nproc)" install

    ####################################################
}
