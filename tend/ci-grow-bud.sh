#!/usr/bin/env bash
set -euo pipefail

target="${1:-}"
if [[ -z "$target" ]]; then
    echo "Usage: ci-grow-bud.sh <bud-target>" >&2
    exit 1
fi

bucket="${target:0:1}"
bucket="${bucket,,}"
bud_base="buds/${bucket}/${target}"
if [[ ! -e "$bud_base" && ! -f "${bud_base}.sh" ]]; then
    bud_base="buds/${target}"
fi

declare -a bud_files=()
if [[ -f "${bud_base}.sh" ]]; then
    bud_files+=("${bud_base}.sh")
elif [[ -d "$bud_base" ]]; then
    if [[ -f "${bud_base}/bud.sh" ]]; then
        bud_files+=("${bud_base}/bud.sh")
    fi
    for f in "${bud_base}"/*.sh; do
        [[ -f "$f" ]] || continue
        [[ "$(basename "$f")" == "bud.sh" ]] && continue
        bud_files+=("$f")
    done
elif [[ "$target" == */* ]]; then
    pkg_only="${target%%/*}"
    pb="buds/${pkg_only:0:1}/${pkg_only}"
    pb="${pb,,}"
    [[ -f "${pb}/bud.sh" ]] && bud_files+=("${pb}/bud.sh")
fi

if [[ "${#bud_files[@]}" -eq 0 ]]; then
    echo "No bud found for target: $target" >&2
    exit 1
fi

mkdir -p "$PWD/artifacts"
sudo mkdir -p /uny/cache
for idx_f in fresh-fruits.idx stored-fruits.idx fruits.idx; do
    [[ -f "harvest/${idx_f}" ]] && sudo cp -f "harvest/${idx_f}" "/uny/cache/${idx_f}"
done

chmod +x tend/grow-fruit.sh
for bud_path in "${bud_files[@]}"; do
    echo "Growing bud: $bud_path"
    sudo env \
        UNY_AUTO_PAT="${UNY_AUTO_PAT:-}" \
        GH_TOKEN="${GH_TOKEN:-}" \
        UNY_TEST_MODE="${UNY_TEST_MODE:-no}" \
        UNY_TEST_REPO="${UNY_TEST_REPO:-unypkg/root}" \
        UNY_FRUITS_REPO="${UNY_FRUITS_REPO:-unypkg/fruits}" \
        UNY_INDEX_TTL="0" \
        UNY_PUBLISH_FRUITS="${UNY_PUBLISH_FRUITS:-yes}" \
        UNY_UNYPKG_DIR="${UNY_UNYPKG_DIR:-$PWD/_unypkg}" \
        UNY_UNYPKG_REF="${UNY_UNYPKG_REF:-release}" \
        UNY_ARTIFACT_DIR="$PWD/artifacts" \
        ./tend/grow-fruit.sh "$bud_path"
done

pkg_name="${target%%/*}"
tmp_pkg_root="$(mktemp -d)"
mkdir -p "${tmp_pkg_root}/${pkg_name}"
sudo cp -a "/uny/pkg/${pkg_name}/"* "${tmp_pkg_root}/${pkg_name}/"
sudo chown -R "$(id -u):$(id -g)" "$tmp_pkg_root"
./tend/harvest.py "$tmp_pkg_root" "$PWD/stanza.idx" "$PWD/artifacts"
rm -rf "$tmp_pkg_root"

if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
    for pdir in "/uny/pkg/${pkg_name}"/*; do
        [[ -d "$pdir" ]] || continue
        echo "### Grown \`${pkg_name}/$(basename "$pdir")\`" >>"$GITHUB_STEP_SUMMARY"
    done
fi
