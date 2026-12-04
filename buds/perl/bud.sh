#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="perl"
pkggit="https://github.com/Perl/perl5.git refs/tags/v[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "gcc" "zlib" "bzip2" "libxcrypt" "less")

pkg_fetch() {
    # shellcheck disable=SC2086
    # shellcheck disable=SC2086
    versubnums="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9]([.0-9]+)+$" | tail -n 20 | grep -Eo "[^v0-9][.0-9]+\." | sed "s|\.||g" | sort -u)"
    versubnum_even="$(for i in $versubnums; do if [[ $((i % 2)) -eq 0 ]]; then echo "$i"; fi; done)"
    versubnum_even_latest="$(echo "$versubnum_even" | tail -n 1)"
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" https://github.com/Perl/perl5.git refs/tags/v[0-9]."$versubnum_even_latest".* | grep -E "v[0-9]+\.[0-9]+\.[0-9]+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    echo "newer" >"release-$pkgname"
    git_clone_source_repo
    archiving_source
}

pkg_build() {
    export BUILD_ZLIB=False
    export BUILD_BZIP2=0

    less_bin=(/uny/pkg/less/*/bin/less)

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
        -Dpager="${less_bin[*]} -isR" \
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
