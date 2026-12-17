#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="groff"

uny_mirror_repo="groff"
uny_mirror_upstream="https://git.savannah.gnu.org/git/groff.git"

pkggit="https://git.savannah.gnu.org/git/groff.git refs/tags/*"

gitdepth="--depth=1"

uny_fetch_deps=("perl" "m4" "autoconf" "automake" "automake/latest:dev" "libtool" "libtool/latest:dev" "texinfo" "gettext" "gettext/latest:dev" "pkgconf" "pkgconf/latest:dev")

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit 2>/dev/null | grep -E "/[0-9.]+$" | tail --lines=1 || true)"
    latest_ver="$(echo "$latest_head" | grep -o "/[0-9.].*" | sed "s|/||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    if [[ -n "$latest_head" ]]; then
        version_details
        if git_clone_source_repo; then
            cd "$pkgname" || exit
            ./bootstrap || exit 1
            cd /uny/sources || exit
            archiving_source
            return 0
        fi
    fi
    latest_ver="$(curl -fsSL https://ftp.gnu.org/gnu/groff/ | grep -oE 'groff-[0-9]+(\.[0-9]+)+\.tar\.gz' | sed -E 's/^groff-//; s/\.tar\.gz$//' | sort -V | tail -n 1)"
    latest_commit_id=""
    [[ -n "$latest_ver" ]] || {
        echo "ERROR: Could not resolve latest groff version." >&2
        exit 1
    }
    version_details
    curl -fsSLO "https://ftp.gnu.org/gnu/groff/groff-${latest_ver}.tar.gz"
}
