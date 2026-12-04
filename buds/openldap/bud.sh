#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="openldap"
pkggit="https://git.openldap.org/openldap/openldap.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "groff")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "OPENLDAP_REL_ENG_[0-9_]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "OPENLDAP_REL_ENG_[0-9_].*" | sed -e "s|OPENLDAP_REL_ENG_||" -e "s|_|.|g")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    #cd "$pkgname" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    autoconf

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/etc/uny \
        --enable-dynamic \
        --disable-debug \
        --disable-slapd

    make -j"$(nproc)" depend
    make -j"$(nproc)"
    make -j"$(nproc)" install

    ####################################################
}
