#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="dejagnu"

uny_mirror_repo="dejagnu"
uny_mirror_upstream="https://git.savannah.gnu.org/git/dejagnu.git"

pkggit="https://git.savannah.gnu.org/git/dejagnu.git refs/tags/dejagnu-[0-9.]*"

gitdepth="--depth=1"

pkg_fetch() {
    local tarball
    tarball="$(curl -fsSL https://ftpmirror.gnu.org/gnu/dejagnu/ | grep -oE 'dejagnu-[0-9]+\.[0-9]+(\.[0-9]+)?\.tar\.gz' | sort -V | tail -n 1)"
    latest_ver="${tarball#dejagnu-}"
    latest_ver="${latest_ver%.tar.gz}"
    latest_commit_id="$latest_ver"
    export latest_commit_id

    rm -rf "dejagnu-${latest_ver}" "${tarball}" "dejagnu-${latest_ver}.tar.zst"
    curl -fsSL "https://ftpmirror.gnu.org/gnu/dejagnu/${tarball}" -o "${tarball}"
    tar -xf "${tarball}"
    rm -f "${tarball}"
    [[ $EUID -eq 0 ]] && chown -R root:root "dejagnu-${latest_ver}"
    if [[ "${UNY_ARCHIVE_FORMAT:-zst}" == "zst" ]]; then
        tar --zstd -cf "dejagnu-${latest_ver}.tar.zst" "dejagnu-${latest_ver}"
    else
        XZ_OPT="--threads=0" tar -cJpf "dejagnu-${latest_ver}.tar.xz" "dejagnu-${latest_ver}"
    fi
    rm -rf "dejagnu-${latest_ver}"
    version_details
}
