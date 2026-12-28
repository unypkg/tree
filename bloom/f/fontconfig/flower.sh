#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="fontconfig"

uny_bdeps=("glibc" "linux-api-headers" "freetype" "expat" "zlib" "pkgconf" "gettext" "gperf" "python" "ninja")

pkg_build() {
    command -v meson >/dev/null 2>&1 || {
        python3 -m venv --system-site-packages /tmp/meson
        /tmp/meson/bin/pip install --no-index --find-links=_wheels -q meson
        export PATH="/tmp/meson/bin:$PATH"
    }
    meson setup build \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --buildtype=release \
        -Ddoc=disabled \
        -Dtests=disabled

    ninja -C build -j"$(nproc)"
    ninja -C build install
}
