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
    # shellcheck disable=SC2016
    while IFS= read -r f; do
        curl -fsSL "https://dovecot.org/res/${f}" -o "src/lib/ucd/${f}" || exit 1
    done < <(grep -oE '\$\(UCD_DIR\)/[A-Za-z0-9._-]+\.txt' src/lib/Makefile.am | sed 's|\$(UCD_DIR)/||' | sort -u)
    [[ -s src/lib/ucd/CaseFolding.txt ]] || exit 1
    cd /uny/sources || exit 1
    rm -f "${pkgname}-${latest_ver}".tar.*
    archiving_source
}
