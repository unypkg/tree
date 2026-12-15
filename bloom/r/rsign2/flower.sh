#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="rsign2"

uny_bdeps=("glibc" "linux-api-headers" "rust")

pkg_build() {
    export SSL_CERT_FILE=/uny/etc/ssl/certs/ca-certificates.crt
    export CARGO_HOME="/uny/build/${pkgname}/cargo-home"
    # Statically link libgcc/libc so bootstrap verification never pulls in full gcc
    export RUSTFLAGS="-C target-feature=+crt-static${RUSTFLAGS:+ ${RUSTFLAGS}}"
    local -a cargo_flags=(--release)
    [[ -f Cargo.lock ]] && cargo_flags+=(--locked)
    if [[ -d vendor ]]; then
        cargo_flags+=(--offline)
    fi
    cargo build "${cargo_flags[@]}"
    install -Dm755 target/release/rsign "/uny/pkg/${pkgname}/${pkgver}/bin/rsign"
}
