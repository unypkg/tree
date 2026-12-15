#!/usr/bin/env bash
set -euo pipefail

target="${1:-}"
if [[ -z "$target" ]]; then
    echo "Usage: ci-grow-bud.sh <bloom-target>" >&2
    exit 1
fi

bucket="${target:0:1}"
bucket="${bucket,,}"
bloom_base="bloom/${bucket}/${target}"
[[ -d "$bloom_base" ]] || bloom_base="bloom/${target}"

declare -a flower_files=()
if [[ -f "${bloom_base}/flower.sh" ]]; then
    flower_files+=("${bloom_base}/flower.sh")
fi
if [[ -d "$bloom_base" ]]; then
    for f in "${bloom_base}"/*/flower.sh; do
        [[ -f "$f" ]] && flower_files+=("$f")
    done
fi

if [[ "${#flower_files[@]}" -eq 0 ]]; then
    echo "No flower.sh found for target: $target" >&2
    exit 1
fi

mkdir -p "$PWD/artifacts"
sudo mkdir -p /uny/cache
for idx_f in fresh-fruits.idx stored-fruits.idx pollen.idx pollen.idx.minisig; do
    [[ -f "harvest/${idx_f}" ]] && sudo cp -f "harvest/${idx_f}" "/uny/cache/${idx_f}"
done

# Pollen-first source preparation
fetched_dir="$(mktemp -d)"
trap 'rm -rf "$fetched_dir"' EXIT
chmod +x tend/fetch-pollen.sh tend/pack-pollen.sh tend/grow-fruit.sh
UNY_POLLEN_STRICT="${UNY_POLLEN_STRICT:-no}" ./tend/fetch-pollen.sh "$target" "$fetched_dir"

for flower_path in "${flower_files[@]}"; do
    echo "Growing flower (offline): $flower_path"
    prefetch_match="$(find "$fetched_dir" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -n 1)"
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
        UNY_PREFETCHED_DIR="${prefetch_match:-}" \
        UNY_OFFLINE_BUILD="${UNY_OFFLINE_BUILD:-yes}" \
        UNY_ARTIFACT_DIR="$PWD/artifacts" \
        ./tend/grow-fruit.sh "$flower_path"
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
