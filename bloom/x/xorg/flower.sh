#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="xorg"

uny_bdeps=("glibc" "linux-api-headers" "python" "libxml2" "libxslt" "ninja")

pkg_build() {
    #pkgname="xorg"
gitdepth="--depth=1"
    #pkgver=2.39
    #get_env_var_values
    #get_include_paths

    export XORG_PREFIX=/uny/pkg/"$pkgname"/"$pkgver"
    local -a xorg_config=(
        --prefix="$XORG_PREFIX"
        --sysconfdir=/uny/etc
        --localstatedir=/var/uny
        --disable-static
    )

    cd util/macros || exit
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}"
    make install
    get_pkgconfig_paths
    cd ../.. || exit

    cd proto/xorgproto || exit
    command -v meson >/dev/null 2>&1 || { "$(uny_latest_pkg_dir python)/bin/python3" -m venv /tmp/meson && /tmp/meson/bin/pip install --no-index --find-links ../../_wheels -q meson && export PATH="/tmp/meson/bin:$PATH"; }
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}"
    mkdir build
    cd build || exit
    meson setup --prefix="$XORG_PREFIX" ..
    ninja
    ninja install
    get_pkgconfig_paths
    cd ../../.. || exit

    cd lib/libxdmcp || exit
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}"
    make -j"$(nproc)"
    make -j"$(nproc)" install
    get_pkgconfig_paths
    cd ../.. || exit

    cd proto/xcbproto || exit
    autoreconf -v --install || exit 1
    PYTHON=python3 ./configure "${xorg_config[@]}"
    make install
    get_pkgconfig_paths
    cd ../.. || exit

    cd lib/libxau || exit
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}"
    make -j"$(nproc)"
    make -j"$(nproc)" install
    get_pkgconfig_paths
    cd ../.. || exit

    cd lib/libxcb || exit
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}" \
        --without-doxygen
    LC_ALL=en_US.UTF-8 make -j"$(nproc)"
    make -j"$(nproc)" install
    get_pkgconfig_paths
    cd ../.. || exit

    cd lib/libxtrans || exit
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}"
    make -j"$(nproc)"
    make -j"$(nproc)" install
    get_pkgconfig_paths
    cd ../.. || exit

    cd lib/libx11 || exit
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}"
    make -j"$(nproc)"
    make -j"$(nproc)" install
    get_pkgconfig_paths
    cd ../.. || exit

    ####################################################
}
