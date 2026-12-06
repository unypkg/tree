#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="dejagnu"
pkggit="https://https.git.savannah.gnu.org/git/dejagnu.git refs/tags/dejagnu-[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "tcl" "expect")

pkg_fetch() {
    # shellcheck disable=SC2086
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "dejagnu-[0-9](\.[0-9]+)+-release$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed -e "s|dejagnu-||" -e "s|-release||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    echo "newer" >"release-$pkgname"
    git_clone_source_repo
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    mkdir -v build
    cd build || exit

    ../configure --prefix=/uny/pkg/"$pkgname"/"$pkgver"
    makeinfo --html --no-split -o doc/dejagnu.html ../doc/dejagnu.texi
    makeinfo --plaintext -o doc/dejagnu.txt ../doc/dejagnu.texi

    make -j"$(nproc)" install
    install -v -dm755 /uny/pkg/"$pkgname"/"$pkgver"/share/doc/dejagnu
    install -v -m644 doc/dejagnu.{html,txt} /uny/pkg/"$pkgname"/"$pkgver"/share/doc/dejagnu

    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        make -j"$(nproc)" check
    fi

    manual_deps=("tcl" "expect")

    ####################################################
}
