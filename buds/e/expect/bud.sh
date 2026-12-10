#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="expect"
pkggit="https://github.com/tcltk-depot/expect.git refs/heads/main"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "tcl")

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --heads $pkggit | tail --lines=1)"
    latest_commit_id="$(echo "$latest_head" | cut -f1)"
    local commit_count
    commit_count="$(uny_git_commit_count "https://github.com/tcltk-depot/expect.git" "main")"
    latest_ver="6.0a2.${commit_count}.${latest_commit_id:0:7}"
    export latest_commit_id
    version_details
    git_clone_source_repo
    archiving_source
}

pkg_build() {
    tcldir=(/uny/pkg/tcl/*)
    [[ -f configure ]] || autoconf -f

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

    mkdir -p /uny/pkg/"$pkgname"/"$pkgver"/lib
    for exp_lib_dir in "${tcldir[0]}"/lib/expect*; do
        [[ -d "$exp_lib_dir" ]] && mv -v "$exp_lib_dir" /uny/pkg/"$pkgname"/"$pkgver"/lib/
    done
    ln -svf /uny/pkg/"$pkgname"/"$pkgver"/lib/expect*/libexpect*.so /uny/pkg/"$pkgname"/"$pkgver"/lib/

    tcldir1=(/uny/pkg/tcl/*/lib/tcl*.*)
    tcldir2=(/uny/pkg/tcl/*/lib/tcl*)
    ln -svf "${tcldir1[@]}" /uny/pkg/"$pkgname"/"$pkgver"/lib/
    ln -svf "${tcldir2[@]}" /uny/pkg/"$pkgname"/"$pkgver"/lib/

    if [[ -e "${tcldir[0]}/bin/expect" ]]; then
        mv -v "${tcldir[0]}/bin/expect" "/uny/pkg/$pkgname/$pkgver/bin/"
    fi

    ####################################################
}
