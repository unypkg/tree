#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="re2c"

uny_bdeps=("glibc" "linux-api-headers" "python" "expat" "openssl")

pkg_build() {
    ./autogen.sh

    ### Minimal build needed for full build
    ./configure \
        --disable-golang \
        --disable-rust \
        --prefix="$PWD"/install

    make -j"$(nproc)"
    make -j"$(nproc)" install
    make -j"$(nproc)" distclean
    ./install/bin/re2c --version

    ### Full build
    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-libs \
        --enable-parsers \
        --enable-lexers \
        --disable-docs \
        --enable-debug \
        RE2C_FOR_BUILD="$PWD"/install/bin/re2c

    # shellcheck disable=SC2038
    find "$PWD"/src -name '*.re' | xargs touch
    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        bash -c "ulimit -s 256; make check -j$(nproc)"
        python run_tests.py --skeleton
    fi
    make -j"$(nproc)" install

    ####################################################
}
