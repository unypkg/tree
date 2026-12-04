#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="ghostscript"
pkggit="https://git.ghostscript.com/ghostpdl.git refs/tags/*"
gitdepth=""

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "fontconfig" "freetype" "libjpeg-turbo" "libpng" "libtiff" "libwebp")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "ghostpdl-[0-9.]+$" | sort --version-sort --field-separator=- --key=2 | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "ghostpdl-[0-9.].*" | sed "s|ghostpdl-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    cd "$pkg_git_repo_dir" || exit
    rm -rf gpdl pcl
    rm -rf freetype jpeg libpng zlib
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b \
        "$(git ls-remote --refs --tags --sort="v:refname" https://github.com/DanBloomberg/leptonica.git refs/tags/* |
            grep -E "/[0-9.]+$" | tail --lines=1 | sed "s|.*refs/[^/]*/||")" https://github.com/DanBloomberg/leptonica.git
    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./autogen.sh \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-compile-inits \
        --with-system-libtiff

    make -j"$(nproc)"
    make -j"$(nproc)" so

    make -j"$(nproc)" install
    make -j"$(nproc)" soinstall &&
        install -v -m644 base/*.h /uny/pkg/"$pkgname"/"$pkgver"/include/ghostscript &&
        ln -sfvn ghostscript /uny/pkg/"$pkgname"/"$pkgver"/include/ps

    ####################################################
}
