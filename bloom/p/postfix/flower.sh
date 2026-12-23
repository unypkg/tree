#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="postfix"

uny_bdeps=("glibc" "linux-api-headers" "lmdb" "libnsl" "cyrus-sasl" "icu" "openssl" "pcre2")

pkg_build() {
    if [[ -d postfix && ! -f makedefs ]]; then
        cd postfix || exit 1
    fi
    unset LD_LIBRARY_PATH

    groupadd -g 32 postfix &&
        groupadd -g 33 postdrop &&
        useradd -c "Postfix Daemon User" -d /var/spool/postfix -g postfix \
            -s /bin/false -u 32 postfix &&
        chown -v postfix:postfix /var/mail

    [[ -d README_FILES ]] && sed -i 's/.\x08//g' README_FILES/*

    sed 's#(uname -r) 2>/dev/null#\(uname -r | grep -o "^[0-9.]\*") 2>/dev/null#' -i makedefs
    # shellcheck disable=SC2016
    sed '/	CCARGS="$CCARGS -DNO_EAI"/a SYSLIBS="\$SYSLIBS $icu_ldflags"' -i makedefs
    # shellcheck disable=SC2016
    sed 's#CCARGS="\$CCARGS -DNO_EAI"#CCARGS="\$CCARGS \$icu_cppflags"#' -i makedefs
    # shellcheck disable=SC2016
    sed 's#CCARGS="\$CCARGS -DNO_EAI"'\'' -DDEF_SMTPUTF8_ENABLE=\\"no\\"'\''#CCARGS="\$CCARGS $(pkgconf --cflags icu-uc icu-i18n)" SYSLIBS="\$SYSLIBS $(pkgconf --libs icu-uc icu-i18n)"#' -i makedefs
    sed "s|-DNO_EAI||g" -i makedefs

    CCARGS="-DNO_NIS -DNO_DB"
    AUXLIBS=""

    local cyrus_dir
    cyrus_dir="$(uny_latest_pkg_dir cyrus-sasl)"
    CCARGS="$CCARGS -DUSE_SASL_AUTH -DUSE_CYRUS_SASL -I${cyrus_dir}/include/sasl"
    AUXLIBS="$AUXLIBS -L${cyrus_dir}/lib -lsasl2"

    CCARGS="$CCARGS -DHAS_LMDB"
    AUXLIBS="$AUXLIBS -llmdb"

    local openssl_dir openssl_inc="" openssl_lib="" d
    openssl_dir="$(uny_latest_pkg_dir openssl 2>/dev/null || true)"
    if [[ -n "$openssl_dir" && -d "${openssl_dir}/include/openssl" ]]; then
        openssl_inc="${openssl_dir}/include/openssl"
        openssl_lib="${openssl_dir}/lib"
    else
        while IFS= read -r d; do
            if [[ -d "${d}/include/openssl" ]]; then
                openssl_inc="${d}/include/openssl"
                openssl_lib="${d}/lib"
                break
            fi
        done < <(find /uny/pkg/openssl -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -Vr)
    fi
    [[ -n "$openssl_inc" ]] || {
        echo "ERROR: OpenSSL headers not found under /uny/pkg/openssl/*" >&2
        exit 1
    }
    CCARGS="$CCARGS -DUSE_TLS -I${openssl_inc}"
    AUXLIBS="$AUXLIBS -L${openssl_lib} -lssl -lcrypto"

    local icu_dir
    icu_dir="$(uny_latest_pkg_dir icu)"
    CCARGS="$CCARGS -I${icu_dir}/include"
    AUXLIBS="$AUXLIBS -L${icu_dir}/lib -licui18n -licuuc -licudata"

    local pcre2_dir
    pcre2_dir="$(uny_latest_pkg_dir pcre2)"
    CCARGS="$CCARGS -DHAS_PCRE=2 -I${pcre2_dir}/include"
    if [[ -x "${pcre2_dir}/bin/pcre2-config" ]]; then
        AUXLIBS_PCRE=$("${pcre2_dir}/bin/pcre2-config" --libs8)
    else
        AUXLIBS_PCRE="-L${pcre2_dir}/lib -lpcre2-8"
    fi

    uny_install_root=/uny/pkg/"$pkgname"/"$pkgver"

    local glibc_ld_path
    glibc_ld_path="$(uny_glibc_ld 2>/dev/null || true)"
    make CCARGS="$CCARGS" AUXLIBS="$AUXLIBS" AUXLIBS_PCRE="$AUXLIBS_PCRE" \
        SHLIB_RPATH="-Wl,--enable-new-dtags ${glibc_ld_path:+-Wl,--dynamic-linker=${glibc_ld_path}} -Wl,-rpath=/uny/pkg/$pkgname/$pkgver/lib:$LIBRARY_PATH" \
        config_directory=/uny/etc/postfix meta_directory=/uny/etc/postfix \
        install_root="$uny_install_root" \
        daemon_directory="$uny_install_root"/lib/postfix \
        command_directory="$uny_install_root"/bin \
        mailq_path="$uny_install_root"/sbin/mailq \
        newaliases_path="$uny_install_root"/bin/newaliases \
        sendmail_path="$uny_install_root"/sbin/sendmail \
        shlib_directory="$uny_install_root"/lib \
        manpage_directory="$uny_install_root"/share/man \
        default_database_type=lmdb default_cache_db_type=lmdb \
        shared=yes pie=yes dynamicmaps=yes \
        makefiles &&
        make

    mkdir -p "$uny_install_root"/lib
    cp -a lib/* "$uny_install_root"/lib/

    mkdir /postfix

    sed "s#^PATH=.*#PATH=$PATH #" -i postfix-install

    sh postfix-install -non-interactive -package \
        install_root=/postfix \
        config_directory=/uny/etc/postfix meta_directory=/uny/etc/postfix \
        daemon_directory="$uny_install_root"/lib/postfix \
        command_directory="$uny_install_root"/bin \
        mailq_path="$uny_install_root"/sbin/mailq \
        newaliases_path="$uny_install_root"/bin/newaliases \
        sendmail_path="$uny_install_root"/sbin/sendmail \
        shlib_directory="$uny_install_root"/lib \
        manpage_directory="$uny_install_root"/share/man

    if [[ -d /postfix/etc ]]; then
        mv -v /postfix/etc /postfix/uny/pkg/"$pkgname"/"$pkgver"/
    elif [[ -d /postfix/uny/etc/postfix ]]; then
        mkdir -p /postfix/uny/pkg/"$pkgname"/"$pkgver"/etc
        cp -a /postfix/uny/etc/postfix/* /postfix/uny/pkg/"$pkgname"/"$pkgver"/etc/
    fi
    cp -a /postfix/uny/pkg/"$pkgname"/"$pkgver"/* "$uny_install_root"/
    mkdir -p "$uny_install_root"/etc

    tee "$uny_install_root"/etc/postfix.service >/dev/null <<EOF
[Unit]
Description=Postfix Mail Transport Agent
After=network.target

[Service]
CapabilityBoundingSet=~ CAP_NET_ADMIN CAP_SYS_ADMIN CAP_SYS_BOOT CAP_SYS_MODULE
ExecReload=${uny_install_root}/bin/postfix reload
ExecStart=${uny_install_root}/bin/postfix start
ExecStop=${uny_install_root}/bin/postfix stop
PIDFile=/var/spool/postfix/pid/master.pid
PrivateDevices=true
PrivateTmp=true
ProtectSystem=true
Restart=always
Type=forking

[Install]
Alias=postfix.service
WantedBy=multi-user.target
EOF

    ####################################################
}
