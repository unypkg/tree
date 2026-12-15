#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="python"
pkggit="https://github.com/python/cpython.git refs/tags/v[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "openssl" "libffi" "expat" "zlib" "zstd" "bzip2" "xz" "sqlite" "readline" "ncurses")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9](.[0-9]+)[^a-z]+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    ### Check if the build should be continued
    version_details


    git_clone_source_repo
    archiving_source
}

pkg_build() {
    get_pkgconfig_paths
    local openssl_dir="" d
    for d in /uny/pkg/openssl/*; do
        if [[ -f "${d}/include/openssl/ssl.h" ]]; then
            openssl_dir="$d"
        fi
    done
    [[ -n "$openssl_dir" ]] || openssl_dir="$(uny_latest_pkg_dir openssl)"

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-shared \
        --with-system-expat \
        --enable-optimizations \
        --with-openssl="${openssl_dir}"

    make -j"$(nproc)"
    make install

    cd "/uny/pkg/python/${pkgver}/bin" || exit
    ln -sfv python3 python
    ln -sfv pip3 pip

    manual_deps=('expat' 'openssl' 'libffi')

    ####################################################
}
