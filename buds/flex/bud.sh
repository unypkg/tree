#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="flex"
pkggit="https://github.com/westes/flex.git refs/tags/v[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "m4")

pkg_fetch() {
    # shellcheck disable=SC2086
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    wget https://github.com/westes/flex/releases/download/v"$latest_ver"/flex-"$latest_ver".tar.gz
    version_details
    echo "newer" >"release-$pkgname"
}

pkg_build() {
    unset LD_RUN_PATH

    sed -i "/math.h/a #include <malloc.h>" src/flexdef.h

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/flex \
        --disable-static

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make check -j"$(nproc)"
    fi
    make install

    ln -sv flex /uny/pkg/"$pkgname"/"$pkgver"/bin/lex

    ####################################################
}
