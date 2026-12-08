#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="postgresql"
pkggit="https://github.com/postgres/postgres.git refs/tags/REL_*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers")

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E 'refs/tags/REL_[0-9]+_[0-9]+$' | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | sed -e 's|.*/REL_||' -e 's|_|.|g')"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    git_clone_source_repo
    archiving_source
}

pkg_build() {
    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver"

    make -j"$(nproc)"
    make -j"$(nproc)" check 
    make -j"$(nproc)" install

    ####################################################
}
