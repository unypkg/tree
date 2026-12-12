#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="rsign2"
pkggit="https://github.com/jedisct1/rsign2.git refs/tags/*"
tag_filter='refs/tags/[0-9]+\.[0-9]+\.[0-9]+$'
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "rust")

pkg_prepare_source() {
    if command -v cargo >/dev/null 2>&1; then
        (
            cd "$pkg_git_repo_dir" || exit 1
            mkdir -p .cargo
            cargo vendor --locked >.cargo/config.toml
        )
    fi
}

pkg_build() {
    export SSL_CERT_FILE=/uny/etc/ssl/certs/ca-certificates.crt
    export CARGO_HOME="/uny/build/${pkgname}/cargo-home"
    local -a cargo_flags=(--release --locked)
    if [[ -d vendor ]]; then
        cargo_flags+=(--offline)
    fi
    cargo build "${cargo_flags[@]}"
    install -Dm755 target/release/rsign "/uny/pkg/${pkgname}/${pkgver}/bin/rsign"
}
