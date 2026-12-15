#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="crowdsec-firewall-bouncer"

uny_bdeps=("glibc" "linux-api-headers" "go" "git")

pkg_build() {
    export GOFLAGS="-mod=vendor"
    make BUILD_VERSION=v"$pkgver" release

    tar xzvf "$pkgname".tgz
    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"

    # shellcheck disable=SC2206
    dir=(${pkgname}-v*)
    mkdir -pv "${dir[0]}"/bin
    mv -v "${dir[0]}"/"$pkgname" "${dir[0]}"/bin/
    cp -a "${dir[0]}"/* /uny/pkg/"$pkgname"/"$pkgver"/

    ####################################################
}
