#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="rsign2"

pkggit="https://github.com/jedisct1/rsign2.git refs/tags/*"

tag_filter='refs/tags/[0-9]+\.[0-9]+\.[0-9]+$'

gitdepth="--depth=1"

uny_fetch_deps=("rust")

pkg_prepare_source() {
    if command -v cargo >/dev/null 2>&1; then
        (
            cd "$pkg_git_repo_dir" || exit 1
            mkdir -p .cargo
            if [[ -f Cargo.lock ]]; then
                cargo vendor --locked >.cargo/config.toml
            else
                cargo vendor >.cargo/config.toml
            fi
        )
    fi
}
