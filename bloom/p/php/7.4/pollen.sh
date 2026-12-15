#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2034,SC2154
php_series="7.4"
source "$(dirname "${BASH_SOURCE[0]}")/../pollen.sh"

pkg_fetch() {
    local cve_head
    cve_head="$(git ls-remote --heads https://github.com/php/php-src.git | grep -iE 'refs/heads/PHP-7\.4.*cve' | tail -n 1 || true)"
    if [[ -n "$cve_head" ]]; then
        latest_head="$cve_head"
        latest_ver="7.4.33.cve1"
        latest_commit_id="$(echo "$latest_head" | cut -f1)"
        export latest_commit_id
        version_details
        git_clone_source_repo
        pkg_prepare_source
        archiving_source
    else
        uny_fetch_git
    fi
}
