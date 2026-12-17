#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="dovecot"

pkggit="https://github.com/dovecot/core.git refs/tags/*"

tag_filter="refs/tags/[0-9]+\.[0-9]+(\.[0-9]+)*$"

gitdepth="--depth=1"

pkg_fetch() {
    uny_fetch_git
    pkg_git_repo_dir="${pkgname}-${latest_ver}"
    cd "$pkg_git_repo_dir" || exit 1
    mkdir -p src/lib/ucd
    while IFS= read -r f; do
        curl -fsSL "https://dovecot.org/res/${f}" -o "src/lib/ucd/${f}" || exit 1
    done < <(sed -n '/^UCD_FILES =/,/^$/p' src/lib/Makefile.am | grep -oE '[A-Za-z0-9._-]+\.txt')
    cd /uny/sources || exit 1
}
