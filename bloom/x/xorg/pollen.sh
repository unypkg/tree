#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="xorg"

gitdepth="--depth=1"

uny_fetch_deps=("python")

pkg_fetch() {
    #pkggit="https://github.com/xorg/xorg.git refs/tags/*"

    ### Get version info from git remote
    # shellcheck disable=SC2086
    #latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]+$" | tail --lines=1)"
    glibc_dir=(/uny/pkg/glibc/*)
    latest_ver="$(basename "${glibc_dir[0]}")"
    latest_ver="${latest_ver%-*}"
    latest_commit_id="$latest_ver"

    version_details


    #git_clone_source_repo

    mkdir -pv xorg/{util,proto,lib}

    # ulti-macros
    cd xorg/util || exit
    git_repo="https://gitlab.freedesktop.org/xorg/util/macros.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "util-macros-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"
    cd /uny/sources || exit

    # xorgproto
    cd xorg/proto || exit
    git_repo="https://gitlab.freedesktop.org/xorg/proto/xorgproto.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "xorgproto-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"

    # xcbproto
    git_repo="https://gitlab.freedesktop.org/xorg/proto/xcbproto.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "xcb-proto-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"
    cd /uny/sources || exit

    # libxdmcp
    cd xorg/lib || exit
    git_repo="https://gitlab.freedesktop.org/xorg/lib/libxdmcp.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "libXdmcp-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"

    # libxau
    git_repo="https://gitlab.freedesktop.org/xorg/lib/libxau.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "libXau-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"

    # libxcb
    git_repo="https://gitlab.freedesktop.org/xorg/lib/libxcb.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "libxcb-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"

    # libxtrans
    git_repo="https://gitlab.freedesktop.org/xorg/lib/libxtrans.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "xtrans-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"

    # libx11
    git_repo="https://gitlab.freedesktop.org/xorg/lib/libx11.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "libX11-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"
    cd /uny/sources || exit
    mkdir -p xorg/_wheels
    python3 -m pip download meson -d xorg/_wheels || exit 1
    archiving_source
}
