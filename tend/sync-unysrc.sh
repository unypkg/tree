#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2034,SC2154
set -euo pipefail

# M4.6.4: Selective mirror sync from flaky/Savannah/SVN upstreams into https://github.com/unysrc/.
# Scans bloom/**/pollen.sh for packages declaring uny_mirror_repo.
# Usage: sync-unysrc.sh [optional-single-pkg]

filter_pkg="${1:-}"
mirror_org="${UNYSRC_ORG:-unysrc}"
gh_token="${UNYSRC_TOKEN:-${GH_TOKEN:-${UNY_AUTO_PAT:-}}}"

retry() {
    local attempts="${UNY_MIRROR_RETRIES:-3}"
    local delay=3 n=1 rc=0
    while true; do
        if "$@"; then return 0; else rc=$?; fi
        if [[ "$n" -ge "$attempts" ]]; then return "$rc"; fi
        echo "WARNING: Attempt ${n}/${attempts} failed (exit ${rc}); retrying in ${delay}s..." >&2
        sleep "$delay"
        n=$((n + 1))
        delay=$((delay * 2))
    done
}

synced=0
failed=0
failed_list=()

shopt -s globstar nullglob
for pfile in bloom/**/pollen.sh; do
    uny_mirror_repo=""
    uny_mirror_upstream=""
    has_custom_mirror="no"
    eval "$(bash -c '
        unset -f pkg_mirror 2>/dev/null || true
        source "$1" >/dev/null 2>&1 || true
        has_fn="no"
        declare -F pkg_mirror >/dev/null 2>&1 && has_fn="yes"
        printf "uny_mirror_repo=%q\nuny_mirror_upstream=%q\nhas_custom_mirror=%q\n" \
            "${uny_mirror_repo:-}" "${uny_mirror_upstream:-}" "$has_fn"
    ' _ "$pfile")"

    [[ -n "$uny_mirror_repo" ]] || continue
    if [[ -n "$filter_pkg" && "$uny_mirror_repo" != "$filter_pkg" ]]; then
        continue
    fi

    echo "=== Mirroring ${uny_mirror_repo} (${uny_mirror_upstream:-custom}) -> ${mirror_org}/${uny_mirror_repo} ==="

    # Ensure destination GitHub repo exists under unysrc org
    if command -v gh >/dev/null 2>&1 && [[ -n "$gh_token" ]]; then
        if ! GH_TOKEN="$gh_token" gh repo view "${mirror_org}/${uny_mirror_repo}" >/dev/null 2>&1; then
            echo "Creating ${mirror_org}/${uny_mirror_repo}..."
            GH_TOKEN="$gh_token" gh repo create "${mirror_org}/${uny_mirror_repo}" --public --description "Mirror of ${uny_mirror_upstream:-upstream} for unypkg" || true
        fi
    fi

    work_dir="$(mktemp -d)"
    mirror_ok=1
    if [[ "$has_custom_mirror" == "yes" ]]; then
        (
            cd "$work_dir"
            # shellcheck source=/dev/null
            source "$(readlink -f "${OLDPWD:-.}/${pfile}")"
            pkg_mirror
        ) || mirror_ok=0
    else
        dest_url="https://github.com/${mirror_org}/${uny_mirror_repo}.git"
        if [[ -n "$gh_token" ]]; then
            dest_url="https://x-access-token:${gh_token}@github.com/${mirror_org}/${uny_mirror_repo}.git"
        fi
        if retry git clone --mirror "$uny_mirror_upstream" "${work_dir}/repo.git"; then
            # Fail loudly if upstream clone yielded zero refs
            local_ref_count="$(git -C "${work_dir}/repo.git" for-each-ref --format='%(refname)' | wc -l | tr -d ' ')"
            if [[ "${local_ref_count:-0}" -eq 0 ]]; then
                echo "ERROR: Mirror clone for ${uny_mirror_repo} yielded 0 refs from ${uny_mirror_upstream}!" >&2
                mirror_ok=0
            else
                # Strip hidden/non-standard refs (e.g. refs/pull/*, refs/remotes/*) that GitHub rejects
                git -C "${work_dir}/repo.git" for-each-ref --format='%(refname)' refs/pull/ refs/remotes/ | while IFS= read -r ref; do
                    [[ -n "$ref" ]] && git -C "${work_dir}/repo.git" update-ref -d "$ref"
                done
                if retry git -C "${work_dir}/repo.git" push --prune "$dest_url" '+refs/heads/*:refs/heads/*' '+refs/tags/*:refs/tags/*'; then
                    # Post-push check: confirm destination mirror is non-empty
                    remote_ref_count="$(git ls-remote "$dest_url" 2>/dev/null | wc -l | tr -d ' ')"
                    if [[ "${remote_ref_count:-0}" -eq 0 ]]; then
                        echo "ERROR: Post-push check failed — ${mirror_org}/${uny_mirror_repo} is still empty (0 refs)!" >&2
                        mirror_ok=0
                    else
                        echo "Verified ${mirror_org}/${uny_mirror_repo} has ${remote_ref_count} refs."
                    fi
                else
                    mirror_ok=0
                fi
            fi
        else
            mirror_ok=0
        fi
    fi
    rm -rf "$work_dir"

    if [[ "$mirror_ok" -eq 1 ]]; then
        echo "OK: ${uny_mirror_repo}"
        synced=$((synced + 1))
    else
        echo "ERROR: Failed to mirror ${uny_mirror_repo}" >&2
        failed=$((failed + 1))
        failed_list+=("$uny_mirror_repo")
    fi
done

echo "Mirror sync summary: synced=${synced} failed=${failed}"
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    {
        echo "### unysrc Mirror Sync Summary"
        echo "- Synced: \`${synced}\`"
        echo "- Failed: \`${failed}\`"
        if [[ "${#failed_list[@]}" -gt 0 ]]; then
            echo "- Failed repos: \`${failed_list[*]}\`"
        fi
    } >>"$GITHUB_STEP_SUMMARY"
fi
[[ "$failed" -eq 0 ]]
