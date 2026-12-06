#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="gperf"
pkggit="https://git.savannah.gnu.org/git/gperf.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    cd "$pkgname" || exit
    ./autopull.sh
    ./autogen.sh
    cd /uny/sources || exit

    version_details
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    sed -i 's/gperf\.pdf//g' doc/Makefile.in

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
                --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/gperf

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j1 check
    fi
    make -j"$(nproc)" install

    ####################################################
}
