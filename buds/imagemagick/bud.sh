#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="imagemagick"
pkggit="https://github.com/imagemagick/imagemagick.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "curl" "libpng" "libjpeg-turbo" "libtiff" "libwebp" "freetype" "libxml2")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "/[0-9.-]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "/[0-9.-].*" | sed -e "s|/||" -e "s|-|.|")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    #cd "$pkgname" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    #unset LD_RUN_PATH

    LDFLAGS="$(for libdir in /uny/pkg/*/*/lib; do echo -n "-L$libdir "; done) $LDFLAGS"
    export LDFLAGS

    [[ ! -L /usr/lib ]] && ln -vs /uny/pkg/glibc/2.39/lib /usr/lib

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/etc/uny \
        --enable-hdri \
        --with-modules \
        --with-perl \
        --disable-static

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
