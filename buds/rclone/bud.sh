#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="rclone"
pkggit="https://github.com/rclone/rclone.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "get_include_paths" "go")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    uny_go_path=/uny/uny/root/go
    uny_go_bin=(/uny/pkg/go/*/bin/go)

    cd "$pkg_git_repo_dir" || exit
    GOPATH="$uny_go_path" "${uny_go_bin[0]}" mod vendor
    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    #unset LD_RUN_PATH
    export CGO_ENABLED=0

    go build

    GOBIN=/uny/pkg/"$pkgname"/"$pkgver"/bin go install

    ####################################################
}
