#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="openresty"

pkggit="https://github.com/openresty/openresty.git refs/tags/v*"

gitdepth="--depth=1"

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]*$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.]*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd openresty || exit
    #wget -O pcre.patch https://patch-diff.githubusercontent.com/raw/openresty/openresty/pull/956.patch
    #git apply pcre.patch
    if ! command -v wget >/dev/null 2>&1 && command -v curl >/dev/null 2>&1; then
        local shim_dir
        shim_dir="$(mktemp -d)"
        cat >"${shim_dir}/wget" <<'SHIM'
#!/usr/bin/env sh
out=""
url=""
while [ $# -gt 0 ]; do
    case "$1" in
        -O|--output-document) out="$2"; shift 2 ;;
        -O*) out="${1#-O}"; shift ;;
        -q|-v|-c|--no-check-certificate) shift ;;
        -T|-t) shift 2 ;;
        --timeout=*|--tries=*) shift ;;
        http://*|https://*|ftp://*) url="$1"; shift ;;
        *) shift ;;
    esac
done
if [ -n "$out" ]; then
    exec curl -fsSL -o "$out" "$url"
else
    exec curl -fsSL -O "$url"
fi
SHIM
        chmod +x "${shim_dir}/wget"
        if ! command -v unix2dos >/dev/null 2>&1; then
            cat >"${shim_dir}/unix2dos" <<'SHIM'
#!/usr/bin/env sh
for f in "$@"; do
    case "$f" in -*) continue ;; esac
    [ -f "$f" ] || continue
    awk '{ sub(/\r$/, ""); printf "%s\r\n", $0 }' "$f" >"$f.tmp" && mv "$f.tmp" "$f"
done
SHIM
            chmod +x "${shim_dir}/unix2dos"
        fi
        PATH="${shim_dir}:$PATH" make
        rm -rf "$shim_dir"
    else
        make
    fi

    cd /uny/sources || exit
    mv openresty openrestysource
    rm openrestysource/openresty-*.tar.*
    mv openrestysource/openresty-* openresty

    lua_resty_http_latest_ver="$(git ls-remote --refs --tags --sort="v:refname" https://github.com/ledgetech/lua-resty-http refs/tags/v* | grep -E "v[0-9.]*$" | tail --lines=1 | cut -f2 | sed "s|refs/tags/||")"
    git clone --depth 1 --branch "$lua_resty_http_latest_ver" https://github.com/ledgetech/lua-resty-http

    #cd openresty/bundle/ngx_stream_lua-* || exit
    #wget -O config.patch https://patch-diff.githubusercontent.com/raw/openresty/stream-lua-nginx-module/pull/335.patch
    #git apply config.patch
    #cd /uny/sources || exit
    archiving_source
}
