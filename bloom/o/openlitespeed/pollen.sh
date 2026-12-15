#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="openlitespeed"

pkggit="https://github.com/litespeedtech/openlitespeed.git refs/tags/*"

gitdepth="--depth=1"

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd "$pkgname" || exit

    #wget -O dist/admin/html.open/lib/jCryption.php https://raw.githubusercontent.com/unysrc/openlitespeed/php-8-fixes/dist/admin/html.open/lib/jCryption.php
    #wget -O dist/admin/misc/genjCryptionKeyPair.php https://raw.githubusercontent.com/unysrc/openlitespeed/php-8-fixes/dist/admin/misc/genjCryptionKeyPair.php

    if [ -e lsquic ]; then
        if [[ -d src/liblsquic ]]; then
            echo Need to git download the submodule ...
            rm -rf lsquic
            git clone https://github.com/litespeedtech/lsquic.git
            cd lsquic || exit

            LIBQUICVER=$(cat ../LSQUICCOMMIT)
            echo "LIBQUICVER is ${LIBQUICVER}"
            git checkout "${LIBQUICVER}"
            git submodule update --init --recursive
            cd .. || exit
        fi
    fi

    git clone https://github.com/cloudflare/zlib.git zlib-cf
    git clone --depth=1 https://github.com/php/php-src.git php-src

    cd /uny/sources || exit
    archiving_source
}
