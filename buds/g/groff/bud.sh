#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="groff"
pkggit="https://git.savannah.gnu.org/git/groff.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "netpbm")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "/[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "/[0-9.].*" | sed "s|/||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd "$pkgname" || exit
    ./bootstrap
    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    mkdir -p doc
    [[ -f doc/gnu.png ]] || touch doc/gnu.png
    [[ -f doc/line-layout.png ]] || touch doc/line-layout.png
    [[ -f doc/gnu.eps ]] || printf '%%!PS-Adobe-3.0 EPSF-3.0\n%%%%BoundingBox: 0 0 1 1\n%%%%EOF\n' > doc/gnu.eps
    PAGE=A4 ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --with-doc=no

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi
    make -j"$(nproc)" install

    ####################################################
}
