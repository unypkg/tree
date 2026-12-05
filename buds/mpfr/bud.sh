#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="mpfr"
pkggit="https://gitlab.inria.fr/mpfr/mpfr.git refs/tags/[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "gmp")

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3)"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    echo "newer" >"release-$pkgname"
    git_clone_source_repo
    cd "$pkg_git_repo_dir" || exit 1
    autoreconf -i
    cd /uny/sources || exit 1
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    sed -e 's/+01,234,567/+1,234,567 /' \
        -e 's/13.10Pd/13Pd/' \
        -i tests/tsprintf.c

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --enable-thread-safe \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/mpfr

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        make -j"$(nproc)" html
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" check
        make install-html
    fi

    make install

    ####################################################
}
