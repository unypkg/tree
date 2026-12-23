#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="python"

uny_bdeps=("glibc" "linux-api-headers" "openssl" "libffi" "expat" "zlib" "zstd" "bzip2" "xz" "sqlite" "readline" "ncurses")

pkg_build() {
    local openssl_dir d
    openssl_dir="$(uny_latest_pkg_dir openssl 2>/dev/null || true)"
    if [[ -z "$openssl_dir" || ! -f "${openssl_dir}/include/openssl/ssl.h" ]]; then
        openssl_dir=""
        while IFS= read -r d; do
            if [[ -f "${d}/include/openssl/ssl.h" ]]; then
                openssl_dir="$d"
                break
            fi
        done < <(find /uny/pkg/openssl -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -Vr)
    fi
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
