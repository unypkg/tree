#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="sqlite"
pkggit="https://github.com/sqlite/sqlite.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "version-[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "version-[0-9.].*" | sed "s|version-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    #cd "$pkg_git_repo_dir" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --enable-all \
        CPPFLAGS="$CPPFLAGS \
        -D SQLITE_ENABLE_COLUMN_METADATA=1 \
        -D SQLITE_ENABLE_UNLOCK_NOTIFY=1 \
        -D SQLITE_ENABLE_DBSTAT_VTAB=1 \
        -D SQLITE_SECURE_DELETE=1" &&
    make -j"$(nproc)"

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --enable-all
    make -j"$(nproc)" install

    ####################################################
}
