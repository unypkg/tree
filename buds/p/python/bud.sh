#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="python"
pkggit="https://github.com/python/cpython.git refs/tags/v[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "openssl" "libffi" "expat" "zlib" "bzip2" "xz" "sqlite" "readline" "ncurses")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9](.[0-9]+)[^a-z]+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    ### Check if the build should be continued
    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo
    archiving_source
}

pkg_build() {
    get_pkgconfig_paths
    openssl_dir=(/uny/pkg/openssl/*)
    #libffi_include_dir=(/uny/pkg/libffi/*/lib/pkgconfig)

    #unset LD_RUN_PATH
    #PKG_CONFIG_PATH="${libffi_include_dir[0]}"

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-shared \
        --with-system-expat \
        --enable-optimizations \
        --with-openssl="${openssl_dir[0]}"

    make -j"$(nproc)"
    make install

    cd /uny/pkg/python/*/bin || exit
    ln -sfv python3 python
    ln -sfv pip3 pip

    manual_deps=('expat' 'openssl' 'libffi')

    ####################################################
}
