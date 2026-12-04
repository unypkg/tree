#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="git"
pkggit="https://git.kernel.org/pub/scm/git/git.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "python" "expat" "openssl" "curl" "pcre2")

pkg_build() {
    #unset LD_RUN_PATH

    make configure

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --with-gitconfig=/etc/uny/gitconfig \
        --with-python=python3

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ln /uny/pkg/"$pkgname"/"$pkgver"/libexec/git-core/git-remote-https /uny/pkg/"$pkgname"/"$pkgver"/bin/git-remote-https
    ln /uny/pkg/"$pkgname"/"$pkgver"/libexec/git-core/git-imap-send /uny/pkg/"$pkgname"/"$pkgver"/bin/git-imap-send

    ####################################################
}
