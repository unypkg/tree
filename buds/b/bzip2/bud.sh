#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="bzip2"
pkggit="https://gitlab.com/bzip2/bzip2.git refs/tags/bzip2-[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers")

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "bzip2-[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|bzip2-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    echo "newer" >"release-$pkgname"
    git_clone_source_repo
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    # shellcheck disable=SC2016
    sed -i 's@\(ln -s -f \)$(PREFIX)/bin/@\1@' Makefile
    sed -i "s@(PREFIX)/man@(PREFIX)/share/man@g" Makefile

    make CC="gcc $LDFLAGS" CFLAGS="$ldflags -fpic -fPIC -Wall -Winline -O2 -g -D_FILE_OFFSET_BITS=64" -f Makefile-libbz2_so
    make clean

    make CC="gcc $LDFLAGS" CFLAGS="$ldflags -Wall -Winline -O2 -g -D_FILE_OFFSET_BITS=64" -j"$(nproc)"
    make PREFIX=/uny/pkg/"$pkgname"/"$pkgver" install

    cp -av libbz2.so.* /uny/pkg/"$pkgname"/"$pkgver"/lib
    ln -sfv libbz2.so.1.0.8 /uny/pkg/"$pkgname"/"$pkgver"/lib/libbz2.so

    cp -v bzip2-shared /uny/pkg/"$pkgname"/"$pkgver"/bin/bzip2
    for i in bzcat bunzip2; do
        ln -sfv bzip2 /uny/pkg/"$pkgname"/"$pkgver"/bin/"$i"
    done

    ####################################################
}
