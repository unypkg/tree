#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="automake"
pkggit="https://https.git.savannah.gnu.org/git/automake.git refs/tags/v[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "m4" "perl" "autoconf")

pkg_fetch() {
    # shellcheck disable=SC2034
    # shellcheck disable=SC2034
    # shellcheck disable=SC2086
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    wget https://ftp.gnu.org/gnu/automake/automake-"$latest_ver".tar.xz
    version_details
    find "$UNY/sources" -maxdepth 1 -mindepth 1 -type d ! -name unygit -exec rm -rf {} +
    echo "Source collection complete in $UNY/sources"
    echo "newer" >"release-$pkgname"
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/automake

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -j$(($(nproc) > 4 ? $(nproc) : 4)) check
    fi
    make install

    # Link libtool m4 files
    automake_aclocal_dir=(/uny/pkg/automake/*/share/aclocal/)
    echo "/uny/pkg/*/*/share/aclocal" >"${automake_aclocal_dir[0]}"dirlist

    ####################################################
}
