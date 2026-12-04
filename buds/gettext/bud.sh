#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="gettext"
pkggit="https://https.git.savannah.gnu.org/git/gettext.git refs/tags/v[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "ncurses")

pkg_fetch() {
    # shellcheck disable=SC2086
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    wget https://ftp.gnu.org/gnu/gettext/gettext-"$latest_ver".tar.xz
    version_details
    echo "newer" >"release-$pkgname"
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/gettext

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" check
    fi

    make install
    chmod -v 0755 /uny/pkg/"$pkgname"/"$pkgver"/lib/preloadable_libintl.so

    ####################################################
}
