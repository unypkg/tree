#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="tcl"
pkggit="https://github.com/tcltk/tcl.git refs/tags/core-[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "zlib")

pkg_fetch() {
    # shellcheck disable=SC2086
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "core-[0-9](-[0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed -e "s|core-||" -e "s|-|.|g")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    echo "newer" >"release-$pkgname"
    git_clone_source_repo
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    pkgshortver="$(echo "$pkgver" | sed -nre 's|^[^0-9]*(([0-9]+\.){1}[0-9]+).*|\1|p')"

    SRCDIR=$(pwd)
    cd unix || exit
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --mandir=/uny/pkg/"$pkgname"/"$pkgver"/share/man

    make -j"$(nproc)"

    sed -e "s|$SRCDIR/unix|/uny/pkg/$pkgname/$pkgver/lib|" \
        -e "s|$SRCDIR|/uny/pkg/$pkgname/$pkgver/include|" \
        -i tclConfig.sh

    tdbcver="$(echo pkgs/tdbc[0-9].* | sed -nre 's/^[^0-9]*(([0-9]+\.)*[0-9]+).*/\1/p')"
    if [[ -n "$tdbcver" && -f "pkgs/tdbc${tdbcver}/tdbcConfig.sh" ]]; then
        sed -e "s|$SRCDIR/unix/pkgs/tdbc$tdbcver|/uny/pkg/$pkgname/$pkgver/lib/tdbc$tdbcver|" \
            -e "s|$SRCDIR/pkgs/tdbc$tdbcver/generic|/uny/pkg/$pkgname/$pkgver/include|" \
            -e "s|$SRCDIR/pkgs/tdbc$tdbcver/library|/uny/pkg/$pkgname/$pkgver/lib/tcl$pkgshortver|" \
            -e "s|$SRCDIR/pkgs/tdbc$tdbcver|/uny/pkg/$pkgname/$pkgver/include|" \
            -i pkgs/tdbc"$tdbcver"/tdbcConfig.sh
    fi

    itclver="$(echo pkgs/itcl[0-9].* | sed -nre 's/^[^0-9]*(([0-9]+\.)*[0-9]+).*/\1/p')"
    if [[ -n "$itclver" && -f "pkgs/itcl${itclver}/itclConfig.sh" ]]; then
        sed -e "s|$SRCDIR/unix/pkgs/itcl$itclver|/uny/pkg/$pkgname/$pkgver/lib/itcl$itclver|" \
            -e "s|$SRCDIR/pkgs/itcl$itclver/generic|/uny/pkg/$pkgname/$pkgver/include|" \
            -e "s|$SRCDIR/pkgs/itcl$itclver|/uny/pkg/$pkgname/$pkgver/include|" \
            -i pkgs/itcl"$itclver"/itclConfig.sh
    fi

    unset SRCDIR

    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" test
    fi
    make install

    chmod -v u+w /uny/pkg/"$pkgname"/"$pkgver"/lib/libtcl"$pkgshortver".so

    make install-private-headers

    ln -sfv tclsh"$pkgshortver" /uny/pkg/"$pkgname"/"$pkgver"/bin/tclsh

    ####################################################
}
