#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="mercurial"

gitdepth="--depth=1"

uny_fetch_deps=("python")

pkg_fetch() {
    local tarball
    tarball="$(curl -fsSL https://www.mercurial-scm.org/release/ | grep -oE 'mercurial-[0-9]+\.[0-9]+(\.[0-9]+)?\.tar\.gz' | sort -V | tail -n 1)"
    latest_ver="${tarball#mercurial-}"
    latest_ver="${latest_ver%.tar.gz}"
    latest_commit_id="$latest_ver"
    export latest_commit_id

    rm -rf "mercurial-${latest_ver}" "${tarball}" "mercurial-${latest_ver}.tar.zst"
    curl -fsSL "https://www.mercurial-scm.org/release/${tarball}" -o "${tarball}"
    tar -xf "${tarball}"
    rm -f "${tarball}"
    mkdir -p "mercurial-${latest_ver}/_wheels"
    python3 -m pip download 'setuptools>=77' 'setuptools-scm>=8.1.0' -d "mercurial-${latest_ver}/_wheels"
    [[ $EUID -eq 0 ]] && chown -R root:root "mercurial-${latest_ver}"
    if [[ "${UNY_ARCHIVE_FORMAT:-zst}" == "zst" ]]; then
        tar --zstd -cf "mercurial-${latest_ver}.tar.zst" "mercurial-${latest_ver}"
    else
        XZ_OPT="--threads=0" tar -cJpf "mercurial-${latest_ver}.tar.xz" "mercurial-${latest_ver}"
    fi
    rm -rf "mercurial-${latest_ver}"
    version_details
}
