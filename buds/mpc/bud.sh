#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="mpc"
pkggit="https://gitlab.inria.fr/mpc/mpc.git refs/tags/[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "gmp" "mpfr")

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3)"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    rm -f mpc-*.tar.zst
    wget https://ftp.gnu.org/gnu/mpc/mpc-"$latest_ver".tar.xz
    version_details
    echo "newer" >"release-$pkgname"
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/mpc

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        make -j"$(nproc)" html
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" check
        make install-html
    fi

    make install

    ####################################################
}
