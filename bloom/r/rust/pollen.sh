#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="rust"

pkggit="https://github.com/rust-lang/rust.git refs/tags/1.*"

gitdepth="--depth=1"

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "refs/tags/1\.[0-9]+\.[0-9]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | sed 's|.*/||')"
    latest_commit_id="$(echo "$latest_head" | cut -f1)"
    export latest_commit_id
    version_details

    curl -fsSLO "https://static.rust-lang.org/dist/rustc-${latest_ver}-src.tar.xz"
    tar -xf "rustc-${latest_ver}-src.tar.xz"
    rm -f "rustc-${latest_ver}-src.tar.xz"
    mv "rustc-${latest_ver}-src" "rust-${latest_ver}"

    # Vendor stage0 bootstrap compiler tarballs into build/cache/<date>/ for 100% offline x.py builds
    local s0_date s0_ver cache_dir comp
    s0_date="$(awk -F= '/^compiler_date=/{print $2; exit}' "rust-${latest_ver}/src/stage0")"
    s0_ver="$(awk -F= '/^compiler_version=/{print $2; exit}' "rust-${latest_ver}/src/stage0")"
    if [[ -n "$s0_date" && -n "$s0_ver" ]]; then
        cache_dir="rust-${latest_ver}/build/cache/${s0_date}"
        mkdir -p "$cache_dir"
        for comp in rustc rust-std cargo; do
            echo "Vendoring stage0 ${comp}-${s0_ver}-x86_64-unknown-linux-gnu.tar.xz..."
            curl -fsSL "https://static.rust-lang.org/dist/${s0_date}/${comp}-${s0_ver}-x86_64-unknown-linux-gnu.tar.xz" \
                -o "${cache_dir}/${comp}-${s0_ver}-x86_64-unknown-linux-gnu.tar.xz"
        done
    fi
    pkg_git_repo_dir="rust-${latest_ver}"
}
