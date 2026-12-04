#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="ruby"
pkggit="https://github.com/ruby/ruby.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "libyaml" "openssl" "libffi")

pkg_build() {
    unset LD_RUN_PATH

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-shared \
        --without-baseruby \
        --without-valgrind \
        ac_cv_func_qsort_r=no \
        --docdir=/usr/share/doc/ruby

    make -j"$(nproc)"
    make -j"$(nproc)" -k check
    make -j"$(nproc)" install

    ####################################################
}
