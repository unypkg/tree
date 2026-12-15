#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="gmp"

uny_bdeps=("glibc" "linux-api-headers")

pkg_build() {
    cp -v configfsf.guess config.guess
    cp -v configfsf.sub config.sub
    sed -i '/long long t1;/,+1s/()/(...)/' configure

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --enable-cxx \
        --disable-static \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/gmp

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        make html -j"$(nproc)"
        LD_LIBRARY_PATH="$build_deps/lib" make check 2>&1 | tee gmp-check-log -j"$(nproc)"
        awk '/# PASS:/{total+=$3} ; END{print total}' gmp-check-log
        make install-html
    fi

    make install

    ####################################################
}
