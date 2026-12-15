#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="rclone"

uny_bdeps=("glibc" "linux-api-headers" "go")

pkg_build() {
    export CGO_ENABLED=0
    export GOFLAGS="-mod=vendor"

    go build

    GOBIN=/uny/pkg/"$pkgname"/"$pkgver"/bin go install

    ####################################################
}
