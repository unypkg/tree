#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

UNY_POLLEN_KEEP_GIT="yes"

pkgname="mariadb"

pkggit="https://github.com/MariaDB/server.git"

gitdepth="--depth=1"

pkg_fetch() {
    latest_stable_ver_start="$(curl -fsSL https://downloads.mariadb.org/rest-api/mariadb/ |
        python3 -c 'import json,sys; d=json.load(sys.stdin); print([r["release_id"] for r in d["major_releases"] if r.get("release_status")=="Stable" and r.get("release_support_type")=="Long Term Support"][0])')"

    refs="refs/tags/mariadb-$latest_stable_ver_start.*"

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep "$refs" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "mariadb-[0-9.].*" | sed "s|mariadb-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    #cd "$pkg_git_repo_dir" || exit
    #cd /uny/sources || exit

    keep_git_dir=yes
    archiving_source
}
