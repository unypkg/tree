#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="util-linux"

uny_bdeps=("glibc" "linux-api-headers" "zlib")

pkg_build() {
    #sed -i '/test_mkfds/s/^/#/' tests/helpers/Makemodule.am

    ./configure ADJTIME_PATH=/var/lib/hwclock/adjtime \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --runstatedir=/run \
        --disable-chfn-chsh \
        --disable-login \
        --disable-nologin \
        --disable-su \
        --disable-setpriv \
        --disable-runuser \
        --disable-pylibmount \
        --disable-liblastlog2 \
        --disable-eject \
        --disable-nls \
        --disable-static \
        --without-python \
        --without-systemd \
        --without-systemdsystemunitdir \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/util-linux

    make -j"$(nproc)"

    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        touch /etc/fstab
        chown -R tester .
        su tester -c "make -k -j$(nproc) check"
        chown -R root:root .
    fi
    make install

    ####################################################
}
