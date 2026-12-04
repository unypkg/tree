#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="mercurial"
tag_filter="v[0-9.]+$"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths_temp" "openssl" "libffi" "python")

pkg_build() {
    unset LD_RUN_PATH

    make build

    sed -i '138,142d' Makefile
    TESTFLAGS="-j$(nproc) --tmpdir tmp" make check
    pushd tests  &&
      rm -rf tmp &&
      ./run-tests.py --tmpdir tmp test-gpg.t
    popd || exit

    make PREFIX=/uny/pkg/"$pkgname"/"$pkgver" install-bin

    ####################################################
}
