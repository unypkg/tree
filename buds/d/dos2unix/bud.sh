#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="dos2unix"
pkggit="https://git.code.sf.net/p/dos2unix/dos2unix refs/tags/dos2unix-*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "dos2unix-[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "dos2unix-[0-9.]*" | sed "s|dos2unix-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details
    curl -fsSLO "https://downloads.sourceforge.net/project/dos2unix/dos2unix/${latest_ver}/dos2unix-${latest_ver}.tar.gz"
    tar -xf "dos2unix-${latest_ver}.tar.gz"
    rm -f "dos2unix-${latest_ver}.tar.gz"
    mv "dos2unix-${latest_ver}" dos2unix
    archiving_source
}

pkg_build() {
    cat Makefile | sed "s|prefix.*=.*/usr|prefix=|g" -i Makefile

    make -j"$(nproc)"
    make -j"$(nproc)" check

    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"
    make DESTDIR=/uny/pkg/"$pkgname"/"$pkgver" install

    ####################################################
}
