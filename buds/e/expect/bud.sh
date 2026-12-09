#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="expect"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "tcl")

pkg_fetch() {
    expectver="5.45.4"
    latest_ver="$expectver"
    latest_commit_id="$expectver"
    curl -LO https://prdownloads.sourceforge.net/expect/expect"$expectver".tar.gz
    tar xf expect"$expectver".tar.gz
    rm expect"$expectver".tar.gz
    chown -R root:root expect"$expectver"
    mv expect"$expectver" expect-"$expectver"
    if [[ "${UNY_ARCHIVE_FORMAT:-zst}" == "zst" ]]; then
        tar --zstd -cf expect-"$expectver".tar.zst expect-"$expectver"
    else
        XZ_OPT="--threads=0" tar -cJpf expect-"$expectver".tar.xz expect-"$expectver"
    fi
    rm -rf expect-"$expectver"
    version_details
}

pkg_build() {
    tcldir=(/uny/pkg/tcl/*)

    CFLAGS="${CFLAGS:-} -O2 -Wno-implicit-function-declaration -Wno-implicit-int -Wno-incompatible-pointer-types -std=gnu11" \
        ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --with-tcl="${tcldir[*]}"/lib \
        --enable-shared \
        --mandir=/uny/pkg/"$pkgname"/"$pkgver"/share/man \
        --with-tclinclude="${tcldir[*]}"/include

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make test -j"$(nproc)"
    fi
    make install

    ln -svf expect"${pkgver%-*}"/libexpect"${pkgver%-*}".so /uny/pkg/"$pkgname"/"$pkgver"/lib

    tcldir1=(/uny/pkg/tcl/*/lib/tcl*.*)
    tcldir2=(/uny/pkg/tcl/*/lib/tcl*)
    ln -svf "${tcldir1[@]}" /uny/pkg/"$pkgname"/"$pkgver"/lib/
    ln -svf "${tcldir2[@]}" /uny/pkg/"$pkgname"/"$pkgver"/lib/

    if [[ -e "${tcldir[0]}/bin/expect" ]]; then
        mv -v "${tcldir[0]}/bin/expect" "/uny/pkg/$pkgname/$pkgver/bin/"
    fi

    ####################################################
}
