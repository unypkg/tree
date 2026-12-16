#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="mercurial"

uny_bdeps=("glibc" "linux-api-headers" "openssl" "libffi" "python")

pkg_build() {
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        sed -i '138,142d' Makefile
        TESTFLAGS="-j$(nproc) --tmpdir tmp" make check
        pushd tests &&
            rm -rf tmp &&
            ./run-tests.py --tmpdir tmp test-gpg.t
        popd || exit
    fi

    PIP_NO_INDEX=1 PIP_FIND_LINKS="$(pwd)/_wheels" \
        python3 -m pip install . --prefix="/uny/pkg/$pkgname/$pkgver" --no-deps --ignore-installed --no-index --find-links "$(pwd)/_wheels" -v

    ####################################################
}
