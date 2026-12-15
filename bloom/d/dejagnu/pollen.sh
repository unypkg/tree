#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="dejagnu"

uny_mirror_repo="dejagnu"
uny_mirror_upstream="https://git.savannah.gnu.org/git/dejagnu.git"

pkggit="https://git.savannah.gnu.org/git/dejagnu.git refs/tags/dejagnu-[0-9.]*"

gitdepth="--depth=1"

# Strip legacy CVS-converted tags with malformed missingSpaceBeforeDate headers
# that GitHub's HTTP receive-pack rejects with HTTP 500.
pkg_mirror() {
    set -e
    local dest_url="https://github.com/${UNYSRC_ORG:-unysrc}/${uny_mirror_repo}.git"
    local tok="${UNYSRC_TOKEN:-${GH_TOKEN:-${UNY_AUTO_PAT:-}}}"
    if [[ -n "$tok" ]]; then
        dest_url="https://x-access-token:${tok}@github.com/${UNYSRC_ORG:-unysrc}/${uny_mirror_repo}.git"
    fi
    git clone --mirror "$uny_mirror_upstream" repo.git
    git -C repo.git for-each-ref --format='%(refname)' refs/pull/ refs/remotes/ | while IFS= read -r ref; do
        [[ -n "$ref" ]] && git -C repo.git update-ref -d "$ref"
    done
    # Drop any tag objects flagged by git fsck with malformed headers (strip trailing ':')
    local bad_sha
    while IFS= read -r bad_sha; do
        [[ -n "$bad_sha" ]] || continue
        git -C repo.git for-each-ref --format='%(objectname) %(refname)' refs/tags/ | awk -v s="$bad_sha" '$1==s{print $2}' | while IFS= read -r tref; do
            echo "Dropping malformed legacy tag: ${tref} (${bad_sha})"
            git -C repo.git update-ref -d "$tref"
        done
    done < <(git -C repo.git fsck --no-progress 2>&1 | awk '/^error in tag / { sub(/:$/, "", $4); print $4 }')
    git -C repo.git push --prune "$dest_url" '+refs/heads/*:refs/heads/*' '+refs/tags/*:refs/tags/*'
    local remote_refs
    remote_refs="$(git ls-remote "$dest_url" 2>/dev/null | wc -l | tr -d ' ')"
    echo "Verified ${UNYSRC_ORG:-unysrc}/${uny_mirror_repo} has ${remote_refs} refs."
    [[ "${remote_refs:-0}" -gt 0 ]]
}

pkg_fetch() {
    local tarball
    tarball="$(curl -fsSL https://ftpmirror.gnu.org/gnu/dejagnu/ | grep -oE 'dejagnu-[0-9]+\.[0-9]+(\.[0-9]+)?\.tar\.gz' | sort -V | tail -n 1)"
    latest_ver="${tarball#dejagnu-}"
    latest_ver="${latest_ver%.tar.gz}"
    latest_commit_id="$latest_ver"
    export latest_commit_id

    rm -rf "dejagnu-${latest_ver}" "${tarball}" "dejagnu-${latest_ver}.tar.zst"
    curl -fsSL "https://ftpmirror.gnu.org/gnu/dejagnu/${tarball}" -o "${tarball}"
    tar -xf "${tarball}"
    rm -f "${tarball}"
    [[ $EUID -eq 0 ]] && chown -R root:root "dejagnu-${latest_ver}"
    if [[ "${UNY_ARCHIVE_FORMAT:-zst}" == "zst" ]]; then
        tar --zstd -cf "dejagnu-${latest_ver}.tar.zst" "dejagnu-${latest_ver}"
    else
        XZ_OPT="--threads=0" tar -cJpf "dejagnu-${latest_ver}.tar.xz" "dejagnu-${latest_ver}"
    fi
    rm -rf "dejagnu-${latest_ver}"
    version_details
}
