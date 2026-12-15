#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="expect"

pkggit="https://github.com/tcltk-depot/expect.git refs/heads/main"

gitdepth="--depth=1"

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --heads $pkggit | tail --lines=1)"
    latest_commit_id="$(echo "$latest_head" | cut -f1)"
    local commit_count
    commit_count="$(uny_git_commit_count "https://github.com/tcltk-depot/expect.git" "main")"
    latest_ver="6.0a2.${commit_count}.${latest_commit_id:0:7}"
    export latest_commit_id
    version_details
    git_clone_source_repo
    archiving_source
}
