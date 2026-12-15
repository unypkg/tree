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

    wget -q "https://static.rust-lang.org/dist/rustc-${latest_ver}-src.tar.xz"
    tar -xf "rustc-${latest_ver}-src.tar.xz"
    rm -f "rustc-${latest_ver}-src.tar.xz"
    mv "rustc-${latest_ver}-src" rust
    archiving_source
}
