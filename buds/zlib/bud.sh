#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="zlib"
pkggit="https://github.com/madler/zlib.git refs/tags/v[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers")

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    echo "newer" >"release-$pkgname"
    git_clone_source_repo
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" check
    fi
    make install

    rm -fv /uny/pkg/"$pkgname"/"$pkgver"/lib/libz.a

    ####################################################
}
