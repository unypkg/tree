#!/usr/bin/env bash
# Audit installed/staged packages under <root> (default: /uny/pkg) for any
# non-$ORIGIN RPATH/RUNPATH entries (including leaked /uny/pkg/, /uny/build/, /uny/sources/).
set -euo pipefail

scan_root="${1:-/uny/pkg}"
if [[ ! -d "$scan_root" ]]; then
    echo "ERROR: directory not found: $scan_root" >&2
    exit 1
fi
if ! command -v readelf >/dev/null 2>&1; then
    echo "ERROR: readelf not found" >&2
    exit 1
fi

declare -A affected_pv=()
declare -A affected_pkg=()
bad_files=0

while IFS= read -r -d '' f; do
    magic="$(od -An -N4 -tx1 "$f" 2>/dev/null | tr -d ' \n' || true)"
    [[ "$magic" == "7f454c46" ]] || continue

    bad_rp="$(readelf -d "$f" 2>/dev/null | awk '
        /\((RPATH|RUNPATH)\)/ {
            raw = $0
            if (match(raw, /\[[^]]*\]/)) {
                val = substr(raw, RSTART + 1, RLENGTH - 2)
                n = split(val, parts, ":")
                for (i = 1; i <= n; i++) {
                    e = parts[i]
                    if (e == "") continue
                    if (e ~ /\/uny\/pkg\// || e ~ /\/uny\/build\// || e ~ /\/uny\/sources\// || e !~ /^\$ORIGIN($|\/)/) {
                        print val
                        break
                    }
                }
            }
        }
    ' || true)"
    if [[ -n "$bad_rp" ]]; then
        bad_files=$((bad_files + 1))
        rel="${f#"$scan_root"/}"
        pkg="$(printf '%s' "$rel" | cut -d/ -f1)"
        ver="$(printf '%s' "$rel" | cut -d/ -f2)"
        affected_pv["${pkg}/${ver}"]=1
        affected_pkg["$pkg"]=1
        if [[ "${VERBOSE:-0}" == "1" ]]; then
            printf 'LEAK\t%s\t%s\n' "$rel" "$bad_rp"
        fi
    fi
done < <(find "$scan_root" -path '*/dep' -prune -o -path '*/meta' -prune -o -type f -print0)

echo "Affected <pkg>/<ver> (${#affected_pv[@]} total, ${bad_files} ELF files):"
if [[ ${#affected_pv[@]} -gt 0 ]]; then
    printf '%s\n' "${!affected_pv[@]}" | sort -V
    echo ""
    echo "Unique packages (${#affected_pkg[@]}):"
    printf '%s\n' "${!affected_pkg[@]}" | sort
    exit 1
fi
echo "OK: zero leaked RPATH/RUNPATH entries found under $scan_root"
exit 0
