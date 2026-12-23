#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="openresty"

uny_bdeps=("glibc" "linux-api-headers" "pcre2" "openssl" "zlib" "dos2unix")

pkg_build() {
    #pcre2_path=(/uny/pkg/pcre2/*/)
    #    --with-cc-opt="-I${pcre2_path[0]}include" \
    #    --with-ld-opt="-L${pcre2_path[0]}lib" \

    local openssl_dir ssl_cc_opt="" ssl_ld_opt="" d
    openssl_dir="$(uny_latest_pkg_dir openssl 2>/dev/null || true)"
    if [[ -n "$openssl_dir" && -f "${openssl_dir}/include/openssl/ssl.h" ]]; then
        ssl_cc_opt="-I${openssl_dir}/include"
        [[ -d "${openssl_dir}/lib64" ]] && ssl_ld_opt="-L${openssl_dir}/lib64"
        [[ -d "${openssl_dir}/lib" ]] && ssl_ld_opt="${ssl_ld_opt}${ssl_ld_opt:+ }-L${openssl_dir}/lib"
    else
        while IFS= read -r d; do
            if [[ -f "${d}/include/openssl/ssl.h" ]]; then
                ssl_cc_opt="-I${d}/include"
                [[ -d "${d}/lib64" ]] && ssl_ld_opt="-L${d}/lib64"
                [[ -d "${d}/lib" ]] && ssl_ld_opt="${ssl_ld_opt}${ssl_ld_opt:+ }-L${d}/lib"
                break
            fi
        done < <(find /uny/pkg/openssl -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -Vr)
    fi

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
        # shellcheck disable=SC1003
        sed -e '/\[Install\]/a\' -e 'Alias=openresty.service or.service' -i "$svc"
        if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
            systemctl daemon-reload || true
            systemctl enable uny-openresty || true
            systemctl start uny-openresty || true
        fi
    fi
}
