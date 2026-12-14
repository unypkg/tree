#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="automake"
pkggit="https://https.git.savannah.gnu.org/git/automake.git refs/tags/v[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "m4" "perl" "autoconf")

pkg_fetch() {
    # shellcheck disable=SC2086,SC2034
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit 2>/dev/null | grep -E "v[0-9]([.0-9]+)+$" | tail -n 1 || true)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    if [[ -z "$latest_ver" ]]; then
        latest_ver="$(curl -fsSL https://ftp.gnu.org/gnu/automake/ | grep -oE 'automake-[0-9]+(\.[0-9]+)+\.tar\.xz' | sed -E 's/^automake-//; s/\.tar\.xz$//' | sort -V | tail -n 1)"
        latest_commit_id=""
    fi
    [[ -n "$latest_ver" ]] || { echo "ERROR: Could not resolve latest automake version." >&2; exit 1; }
    curl -fsSLO "https://ftp.gnu.org/gnu/automake/automake-${latest_ver}.tar.xz"
    version_details
}

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/automake

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -j$(($(nproc) > 4 ? $(nproc) : 4)) check
    fi
    make install

    # Link libtool m4 files
    mkdir -p "/uny/pkg/automake/${pkgver}/share/aclocal"
    echo "/uny/pkg/*/*/share/aclocal" >"/uny/pkg/automake/${pkgver}/share/aclocal/dirlist"

    ####################################################
}
