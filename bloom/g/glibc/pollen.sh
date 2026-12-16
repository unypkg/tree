#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="glibc"

gitdepth="--depth=1"

pkg_fetch() {
    if [[ -n "${LFS_GLIBC_VER:-}" ]] && git ls-remote --exit-code --heads https://sourceware.org/git/glibc.git "refs/heads/release/${LFS_GLIBC_VER}/master" >/dev/null 2>&1; then
        pkggit="https://sourceware.org/git/glibc.git refs/heads/release/${LFS_GLIBC_VER}/master"
    else
        pkggit="https://sourceware.org/git/glibc.git refs/heads/release/*/master"
    fi
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --heads --sort="v:refname" $pkggit | grep -E 'refs/heads/release/[0-9]+(\.[0-9]+)*/master$' | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=4)"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    git_clone_source_repo
    newesttimedatafile="$(curl -fsSL https://data.iana.org/time-zones/releases/ | grep -Eo '"tzdata[0-9]+[a-z]+\.tar\.gz"' | tr -d '"' | sort --version-sort | tail -n 1)"
    wget "https://data.iana.org/time-zones/releases/${newesttimedatafile}"
    mkdir -p "${pkg_git_repo_dir}/_tzdata"
    tar -xf "$newesttimedatafile" -C "${pkg_git_repo_dir}/_tzdata"
    rm -f "$newesttimedatafile"
    archiving_source
}
