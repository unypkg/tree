#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="gettext"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "ncurses")

pkg_build() {
    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/gettext

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -j"$(nproc)" check
    fi

    make install
    chmod -v 0755 /uny/pkg/"$pkgname"/"$pkgver"/lib/preloadable_libintl.so

    # Fail loudly if configure silently disabled iconv() (e.g. missing glibc gconv-modules).
    if grep -q '#undef HAVE_ICONV' gettext-tools/config.h 2>/dev/null; then
        echo "ERROR: gettext built without HAVE_ICONV; check glibc lib/gconv." >&2
        return 1
    fi

    ####################################################
}
