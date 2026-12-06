#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="rsync"
pkggit="https://github.com/rsyncproject/rsync.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "openssl")

pkg_build() {
    unset LD_RUN_PATH

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/etc/uny/rsync \
        --disable-lz4 \
        --disable-xxhash \
        --without-included-zlib \
        --disable-idn \
        --disable-md2man

    make -j"$(nproc)"

    make -j"$(nproc)" install

    ####################################################
}

pkg_post_install() {
    getent group rsyncd >/dev/null || groupadd -r rsyncd
    getent passwd rsyncd >/dev/null || useradd -c "rsyncd Daemon User" -d /var/rsync -g rsyncd -s /bin/false -r rsyncd

    mkdir -pv /etc/uny/rsync
    if [[ ! -f /etc/uny/rsync/rsyncd.conf ]]; then
        cat >/etc/uny/rsync/rsyncd.conf <<"EOF"
motd file = /var/rsync/welcome
use chroot = yes

[localhost]
    path = /var/rsync
    comment = Default rsync module
    read only = yes
    list = yes
    uid = rsyncd
    gid = rsyncd
EOF
    fi

    [[ -d /var/rsync ]] || install -v -dm 755 -o rsyncd -g rsyncd /var/rsync
}
