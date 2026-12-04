#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libpsl"
pkggit="https://github.com/rockdaboot/libpsl.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "python" "libidn2" "libunistring")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "/[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "/[0-9.].*" | sed "s|/||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    #get_pkgconfig_paths
    #automake_bin_path=(/uny/pkg/automake/*/bin)
    #PATH="${automake_bin_path[0]}":"$PATH"
    #export PATH

    cd "$pkgname" || exit
    git submodule init
    git submodule update
    rm -f gtk-doc.make 2>/dev/null
    echo "EXTRA_DIST =" >gtk-doc.make
    echo "CLEANFILES =" >>gtk-doc.make
    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    autoreconf --install --force --symlink

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    make -j"$(nproc)" check
    make -j"$(nproc)" install

    ####################################################
}
