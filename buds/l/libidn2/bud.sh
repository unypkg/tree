#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libidn2"
pkggit="https://gitlab.com/libidn/libidn2.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "libunistring" "gperf")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    wget -q "https://ftpmirror.gnu.org/gnu/libidn/libidn2-${latest_ver}.tar.gz"
    tar xf "libidn2-${latest_ver}.tar.gz"
    rm -f "libidn2-${latest_ver}.tar.gz"
    mv "libidn2-${latest_ver}" libidn2

    version_details
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
                --disable-static

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    make -j"$(nproc)" install

    ####################################################
}
