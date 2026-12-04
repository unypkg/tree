#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libxml2"
pkggit="https://github.com/GNOME/libxml2.git refs/tags/v*"
tag_filter="v[0-9.]*$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "python" "expat" "openssl")

pkg_build() {
    # Link libtool m4 files
    automake_aclocal_dir=(/uny/pkg/automake/*/share/aclocal/)
    echo "/uny/pkg/*/*/share/aclocal" >"${automake_aclocal_dir[0]}"dirlist

    unset LD_RUN_PATH

    ./autogen.sh --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/etc \
        --enable-static \
        --with-history \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/libxml2

    make -j"$(nproc)"
    make -j"$(nproc)" install

    rm -vf /uny/pkg/"$pkgname"/"$pkgver"/lib/libxml2.la
    cp -a /uny/pkg/"$pkgname"/"$pkgver"/include/libxml2/libxml/* /uny/pkg/"$pkgname"/"$pkgver"/include/
    rm -rf /uny/pkg/"$pkgname"/"$pkgver"/include/libxml2/libxml
    #rmdir /uny/pkg/"$pkgname"/"$pkgver"/include/libxml2
    ln -s /uny/pkg/"$pkgname"/"$pkgver"/include /uny/pkg/"$pkgname"/"$pkgver"/include/libxml2/libxml
    ln -s /uny/pkg/"$pkgname"/"$pkgver"/include /uny/pkg/"$pkgname"/"$pkgver"/include/libxml

    ####################################################
}
