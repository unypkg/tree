#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="expect"

uny_bdeps=("glibc" "linux-api-headers" "tcl")

pkg_build() {
    local tcldir
    tcldir="$(uny_latest_pkg_dir tcl)"
    [[ -f configure ]] || autoconf -f

    CFLAGS="${CFLAGS:-} -O2 -Wno-implicit-function-declaration -Wno-implicit-int -Wno-incompatible-pointer-types -std=gnu11" \
        ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --with-tcl="${tcldir}"/lib \
        --enable-shared \
        --mandir=/uny/pkg/"$pkgname"/"$pkgver"/share/man \
        --with-tclinclude="${tcldir}"/include

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make test -j"$(nproc)"
    fi
    make install

    mkdir -p /uny/pkg/"$pkgname"/"$pkgver"/lib
    local exp_lib_dir
    for exp_lib_dir in "${tcldir}"/lib/expect*; do
        [[ -d "$exp_lib_dir" ]] && mv -v "$exp_lib_dir" /uny/pkg/"$pkgname"/"$pkgver"/lib/
    done
    ln -svf /uny/pkg/"$pkgname"/"$pkgver"/lib/expect*/lib*expect*.so /uny/pkg/"$pkgname"/"$pkgver"/lib/

    local -a tcldir1 tcldir2
    tcldir1=("${tcldir}"/lib/tcl*.*)
    tcldir2=("${tcldir}"/lib/tcl*)
    ln -svf "${tcldir1[@]}" /uny/pkg/"$pkgname"/"$pkgver"/lib/
    ln -svf "${tcldir2[@]}" /uny/pkg/"$pkgname"/"$pkgver"/lib/

    if [[ -e "${tcldir}/bin/expect" ]]; then
        mv -v "${tcldir}/bin/expect" "/uny/pkg/$pkgname/$pkgver/bin/"
    fi

    ####################################################
}
