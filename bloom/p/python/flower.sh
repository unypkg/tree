#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="python"

uny_bdeps=("glibc" "linux-api-headers" "openssl" "libffi" "expat" "zlib" "zstd" "bzip2" "xz" "sqlite" "readline" "ncurses")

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
