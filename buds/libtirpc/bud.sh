#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libtirpc"
pkggit="git://git.linux-nfs.org/projects/steved/libtirpc.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "libtirpc-[0-9-]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "libtirpc-[0-9-].*" | sed -e "s|libtirpc-||" -e "s|-|.|g")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    cd "$pkg_git_repo_dir" || exit
    chmod +x autogen.sh
    ./autogen.sh
    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/etc/uny \
        --disable-static \
        --disable-gssapi

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
