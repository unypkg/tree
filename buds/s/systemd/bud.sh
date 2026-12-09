#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="systemd"
pkggit="https://github.com/systemd/systemd.git refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "python" "curl" "pcre2" "gperf" "ninja" "cmake" "util-linux" "libbpf" "openssl" "libidn2" "libarchive")

pkg_build() {
    command -v meson >/dev/null 2>&1 || { python3 -m venv --system-site-packages /tmp/meson && /tmp/meson/bin/pip install -q meson jinja2 && export PATH="/tmp/meson/bin:$PATH"; }
    sed -i -e 's/GROUP="render"/GROUP="video"/' \
        -e 's/GROUP="sgx", //' rules.d/50-udev-default.rules.in

    mkdir build
    cd build || exit

    CFLAGS="${CFLAGS:-} -Dthread_local=_Thread_local" meson setup .. \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --buildtype=release \
        -Ddefault-dnssec=no \
        -Dfirstboot=false \
        -Dinstall-tests=false \
        -Dldconfig=false \
        -Dman=auto \
        -Dsysusers=false \
        -Drpmmacrosdir=no \
        -Dhomed=disabled \
        -Duserdb=false \
        -Dmode=release \
        -Dpamconfdir=/etc/pam.d \
        -Ddev-kvm-mode=0660 \
        -Dnobody-group=nogroup \
        -Dsysupdate=disabled \
        -Dukify=disabled

    #    -Dpam=enabled \

    ninja
    ninja install

    ####################################################
}
