#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="libgd"
pkggit="https://github.com/libgd/libgd.git refs/tags/gd-*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "cmake" "libpng" "libjpeg-turbo" "libtiff" "libwebp" "freetype")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "gd-[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "gd-[0-9.].*" | sed "s|gd-||")"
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
    unset LD_RUN_PATH

    webp_include_dir=(/uny/pkg/libwebp/*/include/webp)

    cmake \
        -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" \
        -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_INCLUDE_PATH="${webp_include_dir[0]}" \
        -DENABLE_PNG=1 -DENABLE_FREETYPE=1 -DENABLE_JPEG=1 -DENABLE_WEBP=1 \
        -DENABLE_TIFF=1 -DENABLE_GD_FORMATS=1 \
        -DBUILD_TEST=1 -B ./build

    cd build || exit

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}
