#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="cyrus-sasl"
pkggit="https://github.com/cyrusimap/cyrus-sasl refs/tags/*"
tag_filter="cyrus-sasl-[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "lmdb" "libxcrypt")

pkg_build() {
    unset LD_RUN_PATH

    sed '/saslint/a #include <time.h>' -i lib/saslutil.c &&
        sed '/plugin_common/a #include <time.h>' -i plugins/cram.c &&
        sed '/plugin_common/a #include <time.h>' -i plugins/digestmd5.c

    ./autogen.sh

    export CFLAGS="${CFLAGS:-} -std=gnu17"
    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/etc/uny \
        --enable-auth-sasldb \
        --with-dblib=lmdb \
        --with-dbpath=/var/lib/sasl/sasldb2 \
        --with-sphinx-build=no \
        --with-saslauthd=/var/run/saslauthd

    make -j1

    make -j1 install

    ####################################################
}
