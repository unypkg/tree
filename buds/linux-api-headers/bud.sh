#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="linux-api-headers"
pkggit="https://git.kernel.org/pub/scm/linux/kernel/git/stable/linux.git refs/heads/linux-rolling-stable"
gitdepth="--depth=1"

uny_bdeps=()

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --heads --sort="v:refname" $pkggit | tail --lines=1)"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    export latest_commit_id
    rm -f "${pkgname}"-*.tar.* "vdet-${pkgname}" "release-${pkgname}"
    git_clone_source_repo
    # shellcheck disable=SC2086
    latest_ver="$(git ls-remote --refs --tags --sort="v:refname" $pkg_git_repo | grep -Ev "\-rc[0-9]" | grep -oE "[0-9]*(([0-9]+\.)*[0-9]+)" | tail -n 1)"
    version_details
    echo "newer" >"release-$pkgname"
    archiving_source
    rm -rf "${pkgname}-${latest_ver}"
}

pkg_build() {
    unset LD_RUN_PATH

    make mrproper
    make headers

    find usr/include -type f ! -name '*.h' -delete
    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"
    cp -rv usr/include /uny/pkg/"$pkgname"/"$pkgver"
}
