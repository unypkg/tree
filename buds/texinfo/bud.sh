#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="texinfo"
pkggit="https://https.git.savannah.gnu.org/git/texinfo.git refs/tags/texinfo-[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "ncurses" "perl" "gettext")

pkg_fetch() {
    # shellcheck disable=SC2086
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "texinfo-[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|texinfo-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    wget https://ftp.gnu.org/gnu/texinfo/texinfo-"$latest_ver".tar.xz
    version_details
    echo "newer" >"release-$pkgname"
}

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" check
    fi
    make install
    make TEXMF=/uny/pkg/"$pkgname"/"$pkgver"/share/texmf install-tex

    ####################################################
}
