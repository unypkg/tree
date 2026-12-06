#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="re2c"
pkggit="https://github.com/skvadrik/re2c.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "python" "expat" "openssl")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "/[0-9.].*" | sed "s|/||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    #cd re2c || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    #unset LD_RUN_PATH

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
