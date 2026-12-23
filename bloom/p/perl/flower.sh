#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="perl"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "zlib" "bzip2" "libxcrypt" "less")

pkg_build() {
    export BUILD_ZLIB=False
    export BUILD_BZIP2=0

    local less_bin
    less_bin="$(uny_latest_pkg_dir less)/bin/less"

    sh Configure -des \
        -Dprefix=/uny/pkg/"$pkgname"/"$pkgver" \
        -Dvendorprefix=/uny/pkg/"$pkgname"/"$pkgver" \
        -Dprivlib=/uny/pkg/"$pkgname"/"$pkgver"/lib/perl5/core_perl \
        -Darchlib=/uny/pkg/"$pkgname"/"$pkgver"/lib/perl5/core_perl \
        -Dsitelib=/uny/pkg/"$pkgname"/"$pkgver"/lib/perl5/site_perl \
        -Dsitearch=/uny/pkg/"$pkgname"/"$pkgver"/lib/perl5/site_perl \
        -Dvendorlib=/uny/pkg/"$pkgname"/"$pkgver"/lib/perl5/vendor_perl \
        -Dvendorarch=/uny/pkg/"$pkgname"/"$pkgver"/lib/perl5/vendor_perl \
        -Dman1dir=/uny/pkg/"$pkgname"/"$pkgver"/share/man/man1 \
        -Dman3dir=/uny/pkg/"$pkgname"/"$pkgver"/share/man/man3 \
        -Dpager="${less_bin} -isR" \
        -Dldflags="$LDFLAGS" \
        -Duseshrplib \
        -Dusethreads

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" TEST_JOBS=$(nproc) make test_harness
    fi
    make install

    unset BUILD_ZLIB BUILD_BZIP2

    ####################################################
}
