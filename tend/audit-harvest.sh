#!/bin/sh
set -eu

fail() {
    printf 'ERROR: %s\n' "$1" >&2
    exit 1
}

[ -d bloom ] || fail "bloom/ directory not found"
[ -f harvest/fresh-fruits.idx ] || fail "harvest/fresh-fruits.idx not found"
[ -f harvest/pollen.idx ] || fail "harvest/pollen.idx not found"
[ -f harvest/fresh-fruits.idx.minisig ] || fail "harvest/fresh-fruits.idx.minisig not found"
[ -f harvest/pollen.idx.minisig ] || fail "harvest/pollen.idx.minisig not found"

flower_count=$(find bloom -type f -name flower.sh | wc -l | tr -d ' ')
fresh_count=$(grep -c '^P:' harvest/fresh-fruits.idx || true)
pollen_count=$(grep -c '^P:' harvest/pollen.idx || true)

[ "$flower_count" -ge 125 ] || fail "flower.sh count ($flower_count) < 125"
[ "$fresh_count" -ge 125 ] || fail "fresh-fruits.idx P: count ($fresh_count) < 125"
[ "$pollen_count" -ge 125 ] || fail "pollen.idx P: count ($pollen_count) < 125"
[ "$flower_count" = "$fresh_count" ] || fail "flower.sh ($flower_count) != fresh-fruits.idx ($fresh_count)"
[ "$pollen_count" -ge "$flower_count" ] || fail "pollen.idx ($pollen_count) < flower.sh ($flower_count)"

tmp_bloom=$(mktemp)
trap 'rm -f "$tmp_bloom"' EXIT

find bloom -type f -name flower.sh | while IFS= read -r path; do
    rel=${path#bloom/*/}
    rel=${rel%/flower.sh}
    printf '%s\n' "$rel"
done | LC_ALL=C sort >"$tmp_bloom"

# 1 & 2. Check every bloom target is in each index and every stanza has P:, V:, and valid t:<epoch>
for idx in harvest/fresh-fruits.idx harvest/pollen.idx; do
    awk -v bloom="$tmp_bloom" -v idx_name="$idx" '
    BEGIN {
        fail = 0
        n_idx = 0
        while ((getline line < bloom) > 0) {
            if (line != "") {
                targets[line] = 1
            }
        }
        close(bloom)
        p = ""; v = ""; t = 0; in_stanza = 0; st_num = 0
    }
    function check_stanza() {
        if (!in_stanza) return
        st_num++
        if (p == "" || v == "" || !t) {
            printf "ERROR: %s stanza #%d (P=%s V=%s) missing P:, V:, or valid t:<epoch>\n", idx_name, st_num, p, v > "/dev/stderr"
            fail = 1
        }
        n_idx++
        pv_list[n_idx] = p "/" v
        p_set[p] = 1
        p = ""; v = ""; t = 0; in_stanza = 0
    }
    /^[[:space:]]*$/ {
        check_stanza()
        next
    }
    {
        in_stanza = 1
        sub(/\r$/, "")
        if (/^P:/) p = substr($0, 3)
        else if (/^V:/) v = substr($0, 3)
        else if (/^t:[0-9]+$/ && length($0) >= 12) t = 1
    }
    END {
        check_stanza()
        for (id in targets) {
            if (index(id, "/") > 0) {
                matched = 0
                for (i = 1; i <= n_idx; i++) {
                    if (index(pv_list[i], id ".") == 1 || pv_list[i] == id) {
                        matched = 1
                        break
                    }
                }
                if (!matched) {
                    printf "ERROR: %s missing slotted target %s\n", idx_name, id > "/dev/stderr"
                    fail = 1
                }
            } else if (!(id in p_set)) {
                printf "ERROR: %s missing package %s\n", idx_name, id > "/dev/stderr"
                fail = 1
            }
        }
        exit fail
    }
    ' "$idx"
done

# 3. Check zero stale pre-b22 glibc, zlib, or zstd refs in D: or R: of harvest/fresh-fruits.idx
awk '
NR == FNR {
    sub(/\r$/, "")
    if (/^P:/) cur_p = substr($0, 3)
    else if (/^V:/) {
        cur_v = substr($0, 3)
        if (cur_p == "glibc" || cur_p == "zlib" || cur_p == "zstd") {
            latest[cur_p] = cur_v
        }
    }
    else if (/^[[:space:]]*$/) { cur_p = ""; cur_v = "" }
    next
}
BEGIN {
    fail = 0
}
{
    sub(/\r$/, "")
    if (/^P:/) pkg = substr($0, 3)
    else if (/^[[:space:]]*$/) pkg = ""
    else if (/^[DR]:/) {
        line = substr($0, 3)
        n = split(line, toks, /[[:space:]]+/)
        for (i = 1; i <= n; i++) {
            tok = toks[i]
            sub(/^[^=]*=/, "", tok)
            for (core in latest) {
                prefix = core "/"
                if (index(tok, prefix) == 1) {
                    ver = substr(tok, length(prefix) + 1)
                    sub(/:.*/, "", ver)
                    if (ver != latest[core]) {
                        printf "ERROR: stale %s ref in %s (%s): %s (expected %s/%s)\n", core, pkg, $1, toks[i], core, latest[core] > "/dev/stderr"
                        fail = 1
                    }
                }
            }
        }
    }
}
END {
    for (core in latest) {
        printf "audit-harvest: active %s=%s\n", core, latest[core]
    }
    if (!("glibc" in latest) || !("zlib" in latest) || !("zstd" in latest)) {
        printf "ERROR: missing core package (glibc/zlib/zstd) in harvest/fresh-fruits.idx\n" > "/dev/stderr"
        fail = 1
    }
    exit fail
}
' harvest/fresh-fruits.idx harvest/fresh-fruits.idx

# 4. Verify SLH-DSA signatures with static rsign
rsign_bin=$(command -v rsign || true)
if [ -z "$rsign_bin" ]; then
    for cand in /uny/pkg/rsign2/*/bin/rsign /uny/nux/bin/rsign "$HOME/.cargo/bin/rsign"; do
        if [ -x "$cand" ]; then
            rsign_bin="$cand"
            break
        fi
    done
fi
[ -n "$rsign_bin" ] || fail "rsign binary not found"

pubkey=""
for cand in "${UNY_KEYS_DIR:-}/current.pub" /uny/pkg/unypkg/keys/current.pub _unypkg/keys/current.pub ../unypkg/keys/current.pub; do
    if [ -n "$cand" ] && [ -f "$cand" ]; then
        pubkey="$cand"
        break
    fi
done
[ -n "$pubkey" ] || fail "current.pub not found"

"$rsign_bin" verify harvest/fresh-fruits.idx -p "$pubkey" -x harvest/fresh-fruits.idx.minisig >/dev/null
"$rsign_bin" verify harvest/pollen.idx -p "$pubkey" -x harvest/pollen.idx.minisig >/dev/null

printf 'audit-harvest: OK (%s bloom targets, fresh-fruits=%s, pollen=%s, SLH-DSA verified)\n' \
    "$flower_count" "$fresh_count" "$pollen_count"
