#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="git"
pkggit="https://git.kernel.org/pub/scm/git/git.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "python" "expat" "openssl" "curl" "pcre2" "zlib")

pkg_build() {
    make configure

    local curl_prefix=""
    if command -v curl-config >/dev/null 2>&1; then
        curl_prefix="$(dirname "$(dirname "$(command -v curl-config)")")"
    fi

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --with-gitconfig=/uny/etc/gitconfig \
        --with-python=python3 \
        ${curl_prefix:+--with-curl="$curl_prefix"}

    local -a make_args=(NO_RUST=1 NO_TCLTK=YesPlease)
    if [[ -n "$curl_prefix" ]]; then
        make_args+=("CURLDIR=$curl_prefix" "CURL_CFLAGS=-I${curl_prefix}/include" "CURL_LDFLAGS=-L${curl_prefix}/lib -lcurl")
    fi

    make -j"$(nproc)" "${make_args[@]}"

    make -j"$(nproc)" "${make_args[@]}" install

    ln /uny/pkg/"$pkgname"/"$pkgver"/libexec/git-core/git-remote-https /uny/pkg/"$pkgname"/"$pkgver"/bin/git-remote-https
    ln /uny/pkg/"$pkgname"/"$pkgver"/libexec/git-core/git-imap-send /uny/pkg/"$pkgname"/"$pkgver"/bin/git-imap-send

    ####################################################
}
