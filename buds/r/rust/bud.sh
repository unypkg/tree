#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="rust"
pkggit="https://github.com/rust-lang/rust.git refs/tags/1.*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "python" "cmake" "ninja" "curl" "openssl" "zlib")

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "refs/tags/1\.[0-9]+\.[0-9]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | sed 's|.*/||')"
    latest_commit_id="$(echo "$latest_head" | cut -f1)"
    export latest_commit_id
    version_details

    wget -q "https://static.rust-lang.org/dist/rustc-${latest_ver}-src.tar.xz"
    tar -xf "rustc-${latest_ver}-src.tar.xz"
    rm -f "rustc-${latest_ver}-src.tar.xz"
    mv "rustc-${latest_ver}-src" rust
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH
    export SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
    export CURL_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt
    if [[ ! -e /lib64/ld-linux-x86-64.so.2 ]]; then
        local ld_so
        ld_so="$(echo /uny/pkg/glibc/*/lib/ld-linux-x86-64.so.2 | awk '{print $1}')"
        if [[ -e "$ld_so" ]]; then
            mkdir -p /lib64
            ln -sfn "$ld_so" /lib64/ld-linux-x86-64.so.2
        fi
    fi

    local targets_toml='"x86_64-unknown-linux-gnu"'
    if [[ -n "${UNY_RUST_TARGETS:-}" ]]; then
        targets_toml=""
        local t
        for t in ${UNY_RUST_TARGETS}; do
            targets_toml="${targets_toml:+${targets_toml}, }\"${t}\""
        done
    fi

    cat >bootstrap.toml <<EOF
change-id = "ignore"

[build]
extended = true
tools = ["cargo", "clippy", "rustfmt", "rust-analyzer"]
target = [${targets_toml}]
docs = false

[install]
prefix = "/uny/pkg/${pkgname}/${pkgver}"
sysconfdir = "etc"
libdir = "lib"

[rust]
channel = "stable"
rpath = true
EOF

    [[ -f .gitmodules ]] || : >.gitmodules
    python3 ./x.py install --config bootstrap.toml -j"$(nproc)"

    local pkg_root="/uny/pkg/${pkgname}/${pkgver}"
    mkdir -p "${pkg_root}/libexec/rust-bin"
    mv "${pkg_root}/bin"/* "${pkg_root}/libexec/rust-bin/"

    cat >"${pkg_root}/libexec/uny-rust-shim" <<'SHIM'
#!/usr/bin/env sh
set -eu

cmd="$(basename "$0")"
toolchain=""

if [ $# -ge 1 ]; then
    case "$1" in
    +*)
        toolchain="${1#+}"
        shift
        ;;
    esac
fi

if [ -z "$toolchain" ]; then
    toolchain="${UNY_RUST_TOOLCHAIN:-${RUSTUP_TOOLCHAIN:-}}"
fi

if [ -z "$toolchain" ]; then
    dir="$PWD"
    while :; do
        if [ -f "$dir/rust-toolchain.toml" ]; then
            toolchain="$(awk '
                /^[[:space:]]*\[toolchain\][[:space:]]*$/ { in_sec=1; next }
                /^[[:space:]]*\[/ { in_sec=0 }
                in_sec && /^[[:space:]]*channel[[:space:]]*=/ {
                    val=$0
                    sub(/^[^=]*=[[:space:]]*/, "", val)
                    sub(/[[:space:]]*(#.*)?$/, "", val)
                    gsub(/^["'\'']|["'\'']$/, "", val)
                    print val
                    exit
                }
            ' "$dir/rust-toolchain.toml")"
            [ -n "$toolchain" ] && break
        elif [ -f "$dir/rust-toolchain" ]; then
            toolchain="$(awk 'NF && $1 !~ /^#/ { print $1; exit }' "$dir/rust-toolchain")"
            [ -n "$toolchain" ] && break
        fi
        [ "$dir" = "/" ] && break
        dir="$(dirname "$dir")"
    done
fi

if [ -z "$toolchain" ]; then
    toolchain="default"
fi

tc_root="/uny/pkg/rust/${toolchain}"
if [ "$toolchain" = "default" ] && [ ! -d "$tc_root" ]; then
    self_dir="$(CDPATH='' cd -- "$(dirname "$0")/.." && pwd)"
    tc_root="$self_dir"
fi

target_bin=""
if [ -x "${tc_root}/libexec/rust-bin/${cmd}" ]; then
    target_bin="${tc_root}/libexec/rust-bin/${cmd}"
elif [ -x "${tc_root}/bin/${cmd}" ] && [ ! -L "${tc_root}/bin/${cmd}" ]; then
    target_bin="${tc_root}/bin/${cmd}"
fi

if [ -z "$target_bin" ]; then
    printf 'uny-rust-shim: toolchain "%s" not found or missing "%s" (%s)\n' "$toolchain" "$cmd" "$tc_root" >&2
    exit 127
fi

exec "$target_bin" "$@"
SHIM
    chmod 0755 "${pkg_root}/libexec/uny-rust-shim"

    local tool
    for tool in rustc cargo rustdoc rustfmt cargo-fmt cargo-clippy clippy-driver rust-analyzer rust-gdb rust-lldb; do
        if [[ -x "${pkg_root}/libexec/rust-bin/${tool}" ]]; then
            ln -sfn "../libexec/uny-rust-shim" "${pkg_root}/bin/${tool}"
        fi
    done
}

pkg_post_install() {
    local base_ver="${UNY_PKG_VER%-*}"
    if [[ -n "$base_ver" && "$base_ver" != "$UNY_PKG_VER" ]]; then
        ln -sfn "$UNY_PKG_DIR" "/uny/pkg/rust/${base_ver}"
    fi
    ln -sfn "$UNY_PKG_DIR" /uny/pkg/rust/default
}
