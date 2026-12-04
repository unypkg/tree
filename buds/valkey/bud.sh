#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="valkey"
pkggit="https://github.com/valkey-io/valkey.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "openssl" "systemd")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "/[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "/[0-9.].*" | sed "s|/||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    #cd "$pkg_git_repo_dir" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    export CFLAGS=""
    export CXXFLAGS="${CFLAGS}"

    make PREFIX=/uny/pkg/"$pkgname"/"$pkgver" USE_SYSTEMD=yes MALLOC=jemalloc BUILD_TLS=yes -j"$(nproc)"
    make -j"$(nproc)" test
    make PREFIX=/uny/pkg/"$pkgname"/"$pkgver" -j"$(nproc)" install

    cp -a utils /uny/pkg/"$pkgname"/"$pkgver"
    sed "s|/usr/local|/uny/pkg/$pkgname/$pkgver|g" -i /uny/pkg/"$pkgname"/"$pkgver"/utils/systemd-valkey_server.service
    sed -e '/^\[Service\]/a\' -e 'RuntimeDirectory=valkey' -i /uny/pkg/"$pkgname"/"$pkgver"/utils/systemd-valkey_server.service
    sed "s|/usr/local|/uny/pkg/$pkgname/$pkgver|g" -i /uny/pkg/"$pkgname"/"$pkgver"/utils/systemd-valkey_multiple_servers@.service

    mkdir /uny/pkg/"$pkgname"/"$pkgver"/etc
    cp -a valkey.conf /uny/pkg/"$pkgname"/"$pkgver"/etc/
    sed "s|# supervised auto|supervised auto|" -i /uny/pkg/"$pkgname"/"$pkgver"/etc/valkey.conf
    sed "s|dir ./|dir /var/lib/valkey|" -i /uny/pkg/"$pkgname"/"$pkgver"/etc/valkey.conf
    sed "s|/run/|/run/valkey/|g" -i /uny/pkg/"$pkgname"/"$pkgver"/etc/valkey.conf
    sed "s|^pidfile.*|pidfile /run/valkey/valkey.pid|" -i /uny/pkg/"$pkgname"/"$pkgver"/etc/valkey.conf
    sed "s|# unixsocket .*|unixsocket /run/valkey/valkey.sock|" -i /uny/pkg/"$pkgname"/"$pkgver"/etc/valkey.conf
    sed "s|# unixsocketperm .*|unixsocketperm 770|" -i /uny/pkg/"$pkgname"/"$pkgver"/etc/valkey.conf
    sed "s|# unixsocketgroup .*|unixsocketgroup unyweb|" -i /uny/pkg/"$pkgname"/"$pkgver"/etc/valkey.conf

    ####################################################
}
