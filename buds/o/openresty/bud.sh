#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="openresty"
pkggit="https://github.com/openresty/openresty.git refs/tags/v*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "pcre2" "openssl" "zlib" "dos2unix")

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

pkg_build() {
    #pcre2_path=(/uny/pkg/pcre2/*/)
    #    --with-cc-opt="-I${pcre2_path[0]}include" \
    #    --with-ld-opt="-L${pcre2_path[0]}lib" \

    local ssl_cc_opt="" ssl_ld_opt="" d
    for d in /uny/pkg/openssl/*; do
        if [[ -f "${d}/include/openssl/ssl.h" ]]; then
            ssl_cc_opt="-I${d}/include"
            [[ -d "${d}/lib64" ]] && ssl_ld_opt="-L${d}/lib64"
            [[ -d "${d}/lib" ]] && ssl_ld_opt="${ssl_ld_opt}${ssl_ld_opt:+ }-L${d}/lib"
            break
        fi
    done

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        ${ssl_cc_opt:+--with-cc-opt="$ssl_cc_opt"} \
        --with-ld-opt="${ssl_ld_opt}${ssl_ld_opt:+ }$LDFLAGS" \
        --conf-path=/uny/etc/openresty/nginx.conf \
        --with-openssl-opt=enable-ec_nistp_64_gcc_128 \
        --with-openssl-opt=no-weak-ssl-ciphers \
        --with-pcre-jit \
        --with-luajit \
        --with-threads \
        --with-file-aio \
        --with-http_dav_module \
        --with-http_gzip_static_module \
        --with-http_realip_module \
        --with-http_ssl_module \
        --with-http_stub_status_module \
        --with-mail \
        --with-mail_ssl_module \
        --with-http_v2_module \
        --with-stream \
        --with-stream_ssl_module \
        --with-http_iconv_module \
        -j"$(nproc)"

    make -j"$(nproc)"

    make install

    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"/nginx/conf
    cp -a /uny/etc/openresty/* /uny/pkg/"$pkgname"/"$pkgver"/nginx/conf/
    sed "s|.*pid.*|pid /run/openresty/openresty.pid;|" -i /uny/pkg/"$pkgname"/"$pkgver"/nginx/conf/nginx.conf

    if [[ -d /sources/lua-resty-http/lib/resty ]]; then
        mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"/lualib/resty
        cp -a /sources/lua-resty-http/lib/resty/* /uny/pkg/"$pkgname"/"$pkgver"/lualib/resty/
    fi

    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"/systemd
    tee /uny/pkg/"$pkgname"/"$pkgver"/systemd/openresty.service <<EOF
[Unit]
Description=The OpenResty Application Platform
After=syslog.target network-online.target remote-fs.target nss-lookup.target
Wants=network-online.target

[Service]
Type=forking
ExecStartPre=/uny/pkg/$pkgname/$pkgver/nginx/sbin/nginx -t
ExecStart=/uny/pkg/$pkgname/$pkgver/nginx/sbin/nginx
ExecStartPost=/usr/bin/env bash -c "sleep 1"
ExecReload=/usr/bin/env bash -c "kill -s HUP \$MAINPID"
ExecStop=/usr/bin/env bash -c "kill -s QUIT \$MAINPID"
RuntimeDirectory=openresty
PIDFile=/run/openresty/openresty.pid
PrivateTmp=true

[Install]
WantedBy=multi-user.target
EOF

    ####################################################
}

pkg_post_install() {
    cd "$UNY_PKG_DIR" || exit 1
    mkdir -pv /uny/etc/openresty/{sites-enabled,sites-available,conf.d} /var/www /var/log/openresty
    if [[ ! -s /uny/etc/openresty/nginx.conf && -d nginx/conf ]]; then
        cp -a nginx/conf/* /uny/etc/openresty/
    fi
    touch /var/log/openresty/error.log

    if [[ -f systemd/openresty.service ]]; then
        mkdir -p /etc/systemd/system
        local svc="/etc/systemd/system/uny-openresty.service"
        cp -a systemd/openresty.service "$svc"
        sed -e '/\[Install\]/a\' -e 'Alias=openresty.service or.service' -i "$svc"
        if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
            systemctl daemon-reload || true
            systemctl enable uny-openresty || true
            systemctl start uny-openresty || true
        fi
    fi
}
