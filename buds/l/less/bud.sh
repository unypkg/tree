#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="less"
pkggit="https://github.com/gwsw/less.git refs/tags/v[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "ncurses")
uny_fetch_deps=("perl" "autoconf" "automake")

pkg_fetch() {
    # shellcheck disable=SC2086
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    git_clone_source_repo
    cd "$pkg_git_repo_dir" || exit 1
    make -f Makefile.aut all distfiles
    cd /uny/sources || exit 1
    archiving_source
}

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" --sysconfdir=/etc

    make -j"$(nproc)"
    make -f Makefile.aut less.nro lesskey.nro lessecho.nro

    make install

    ####################################################
}
