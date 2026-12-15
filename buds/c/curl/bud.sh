#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="curl"
pkggit="https://github.com/curl/curl.git"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "libpsl" "libidn2" "libunistring" "nghttp2" "openssl" "zlib" "zstd")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "/curl-[0-9_]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "curl-[0-9_].*" | sed -e "s|curl-||" -e "s|_|.|g")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    #cd "$pkgname" || exit
    #autoreconf -fi
    #cd /uny/sources || exit

    version_details
    archiving_source
}

pkg_build() {
    find /uny/pkg/*/*/lib -maxdepth 1 -name '*.la' -delete 2>/dev/null || true
    autoreconf -fi

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static                        \
        --with-openssl                          \
        --with-libidn2                          \
        --enable-threaded-resolver              \
        --with-ca-bundle=/etc/ssl/certs/ca-certificates.crt \
        --with-ca-path=/etc/ssl/certs

    make -j"$(nproc)"

    make -j"$(nproc)" install

    rm -rf docs/examples/.deps &&
    find docs \( -name Makefile\* -o  \
                 -name \*.1       -o  \
                 -name \*.3       -o  \
                 -name CMakeLists.txt \) -delete &&
    mkdir -p /uny/pkg/"$pkgname"/"$pkgver"/share/doc
    cp -v -R docs -T /uny/pkg/"$pkgname"/"$pkgver"/share/doc/curl

    ####################################################
}
