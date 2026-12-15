#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="netpbm"

pkg_fetch() {
    #pkggit="https://github.com/netpbm/netpbm.git refs/tags/*"
    #gitdepth="--depth=1"

    ### Get version info from git remote
    # shellcheck disable=SC2086
    #latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]+$" | tail --lines=1)"
    local eff_url
    eff_url="$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://sourceforge.net/projects/netpbm/files/latest/download)"
    latest_ver="$(printf '%s\n' "$eff_url" | grep -oE 'netpbm-[0-9.]+' | head -n 1 | sed -e 's|netpbm-||' -e 's|\.$||')"
    latest_commit_id="$latest_ver"
    export latest_commit_id

    version_details


    #git_clone_source_repo

    curl -fsSL -L https://sourceforge.net/projects/netpbm/files/latest/download -o netpbm.tgz
    tar xf netpbm.tgz
    rm netpbm.tgz
    mv netpbm-"$latest_ver" netpbm

    #cd "$pkgname" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}
