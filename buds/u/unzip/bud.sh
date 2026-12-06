#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="unzip"
pkggit=""
gitdepth=""

uny_bdeps=("glibc" "linux-api-headers")

pkg_fetch() {

    ### Get version info from git remote
    latest_head="no-head"
    latest_ver="6.0"
    latest_commit_id="no-commit"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    wget https://sourceforge.net/projects/infozip/files/UnZip%206.x%20%28latest%29/UnZip%206.0/unzip60.tar.gz
    tar xf unzip60.tar.gz
    rm -f unzip60.tar.gz
    mv unzip60 unzip

    cd /uny/sources/unzip || exit
    wget https://www.linuxfromscratch.org/patches/blfs/12.2/unzip-6.0-consolidated_fixes-1.patch
    wget https://www.linuxfromscratch.org/patches/blfs/12.2/unzip-6.0-gcc14-1.patch
    patch -Np1 -i unzip-6.0-consolidated_fixes-1.patch
    patch -Np1 -i unzip-6.0-gcc14-1.patch
    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    make -j"$(nproc)" -f unix/Makefile generic LOCAL_UNZIP="-std=gnu17"

    make -j"$(nproc)" prefix=/uny/pkg/"$pkgname"/"$pkgver" -f unix/Makefile install

    ####################################################
}
