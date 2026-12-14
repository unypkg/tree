#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="openlitespeed"
pkggit="https://github.com/litespeedtech/openlitespeed.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "curl" "cmake" "libaio" "go" "pcre2" "expat" "libxml2" "brotli" "boringssl" "re2c" "libevent" "libbcrypt" "libinjection" "ip2location" "libmaxminddb" "udns" "lmdb" "yajl" "libcap" "libxcrypt" "zlib")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "v[0-9.].*" | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    cd "$pkgname" || exit

    #wget -O dist/admin/html.open/lib/jCryption.php https://raw.githubusercontent.com/unysrc/openlitespeed/php-8-fixes/dist/admin/html.open/lib/jCryption.php
    #wget -O dist/admin/misc/genjCryptionKeyPair.php https://raw.githubusercontent.com/unysrc/openlitespeed/php-8-fixes/dist/admin/misc/genjCryptionKeyPair.php

    if [ -e lsquic ]; then
        if [[ -d src/liblsquic ]]; then
            echo Need to git download the submodule ...
            rm -rf lsquic
            git clone https://github.com/litespeedtech/lsquic.git
            cd lsquic || exit

            LIBQUICVER=$(cat ../LSQUICCOMMIT)
            echo "LIBQUICVER is ${LIBQUICVER}"
            git checkout "${LIBQUICVER}"
            git submodule update --init --recursive
            cd .. || exit
        fi
    fi

    git clone https://github.com/cloudflare/zlib.git zlib-cf
    git clone --depth=1 https://github.com/php/php-src.git php-src

    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    mkdir -p /sources/third-party/lib
    #cp /uny/pkg/brotli/*/lib/*.a /sources/third-party/lib/
    find /uny/pkg/brotli/*/lib/ -name "*.a" -exec bash -c 'subs="$(basename $1)"; cp "$1" "/sources/third-party/lib/${subs%.a}-static.a"' _ {} \;
    for f in /uny/pkg/boringssl/*/lib/*.a /uny/pkg/libxml2/*/lib/*.a /uny/pkg/expat/*/lib/*.a; do
        [[ -e "$f" ]] && cp "$f" /sources/third-party/lib/
    done

    cd zlib-cf || exit
    CFLAGS="-fPIC -O3 -std=gnu89" ./configure --prefix=/sources/third-party --static
    make install
    cd .. || exit

    function commentout {
        sed -i -e "s/$1/#$1/g" "$2"
    }

    commentout 'add_definitions(-DRUN_TEST)' CMakeLists.txt
    commentout 'add_definitions(-DPOOL_TESTING)' CMakeLists.txt
    commentout 'add_definitions(-DTEST_OUTPUT_PLAIN_CONF)' CMakeLists.txt
    commentout 'add_definitions(-DDEBUG_POOL)' CMakeLists.txt

    commentout 'set(libUnitTest' CMakeLists.txt

    commentout 'find_package(ZLIB' CMakeLists.txt
    commentout 'find_package(PCRE' CMakeLists.txt
    # commentout 'find_package(EXPAT REQUIRED)'
    commentout 'add_subdirectory(test)' CMakeLists.txt

    commentout 'SET (CMAKE_C_COMPILER' CMakeLists.txt
    commentout 'SET (CMAKE_CXX_COMPILER' CMakeLists.txt

    sed -i -e "s/\${unittest_STAT_SRCS}//g" src/CMakeLists.txt
    sed -i -e "s/libstdc++.a//g" src/CMakeLists.txt
    sed -i -e "s/-nodefaultlibs //g" src/CMakeLists.txt
    sed -i -e "s/-nodefaultlibs libstdc++.a//g" src/modules/modsecurity-ls/CMakeLists.txt
    sed -i -e "s/-nodefaultlibs libstdc++.a//g" src/modules/lua/CMakeLists.txt

    sed "s|/var/run/openlitespeed.pid|/run/openlitespeed/openlitespeed.pid|g" -i src/main/lshttpdmain.cpp

    find . -type f -exec sed -i -e 's|/tmp/lshttpd|/run/openlitespeed|g' {} \;
    find dist/admin/html.open -type f -exec sed -i -e 's|lshttpd.pid|openlitespeed.pid|g' {} \;

    service_file="dist/admin/misc/lshttpd.service.in"
    sed "s|KillMode=none|KillMode=mixed|" -i "$service_file"
    sed "s|PIDFile=/var/run/openlitespeed.pid|PIDFile=/run/openlitespeed/openlitespeed.pid|" -i "$service_file"
    sed '/\[Service\]/a RuntimeDirectoryMode=777' -i "$service_file"
    sed '/\[Service\]/a RuntimeDirectory=openlitespeed' -i "$service_file"

    commentout ls_llmq.c src/lsr/CMakeLists.txt
    commentout ls_llxq.c src/lsr/CMakeLists.txt

    CUR_PATH="$(pwd)"
    cd src/modules/lsrecaptcha || exit
    export GOPATH=$CUR_PATH/src/modules/lsrecaptcha
    export GO111MODULE=off
    go build lsrecaptcha
    cp lsrecaptcha ../../../dist/lsrecaptcha/_recaptcha
    cd ../../../

    sed -i 's/SSL_add_dir_cert_subjects_to_stack([^)]*)/1/g' src/sslpp/sslutil.cpp
    boringssl_dir=(/uny/pkg/boringssl/*)
    sed -i -e "s|libssl\.a|${boringssl_dir[0]}/lib/libssl.so|g" \
        -e "s|libcrypto\.a|${boringssl_dir[0]}/lib/libcrypto.so|g" \
        -e "s|libdecrepit\.a||g" \
        -e "s|libpcre2-8\.a|pcre2-8|g" \
        CMakeLists.txt src/CMakeLists.txt

    rm -f CMakeCache.txt
    rm -f build/CMakeCache.txt

    mkdir build
    cd build || exit

    boringssl_dir=(/uny/pkg/boringssl/*)
    cmake -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_C_FLAGS="-I${boringssl_dir[0]}/include" \
        -DCMAKE_CXX_FLAGS="-I${boringssl_dir[0]}/include" \
        -Wno-dev \
        -DMOD_PAGESPEED="OFF" \
        -DMOD_SECURITY="OFF" \
        -DMOD_LUA="OFF" ..

    make -j"$(nproc)"
    cd .. || exit

    # Build simplified php for OLS
    cur_dir="$(pwd)"
    cd "$cur_dir/php-src" || exit

    ./buildconf --force
    ./configure --prefix=/tmp --disable-all --enable-litespeed --enable-session --enable-posix --enable-xml --without-libxml --with-expat --with-zlib --enable-sockets --enable-bcmath
    make -j"$(nproc)"
    local lsphp_bin="sapi/litespeed/lsphp"
    [[ -f "$lsphp_bin" ]] || lsphp_bin="sapi/litespeed/php"
    chmod a+rx "$lsphp_bin"

    cd "$cur_dir" || exit

    ########################################################
    # Installation

    cp build/src/openlitespeed dist/bin/
    for f in bin/*; do
        [[ -e "$f" ]] && cp -a "$f" dist/bin/
    done

    if [ -e build/support/unmount_ns/unmount_ns ]; then
        cp build/support/unmount_ns/unmount_ns dist/bin/
    fi

    if [ ! -d dist/modules/ ]; then
        mkdir dist/modules/
    fi
    for module in build/src/modules/*; do
        for so in "${module}"/*.so; do
            [[ -e "$so" ]] && cp -f "$so" dist/modules/
        done
    done

    cat >dist/ols.conf <<END
#If you want to change the default values, please update this file.

SERVERROOT=/uny/pkg/"$pkgname"/"$pkgver"
OPENLSWS_USER=unyweb
OPENLSWS_GROUP=unyweb
OPENLSWS_ADMIN=unyadm
OPENLSWS_EMAIL=root@localhost
OPENLSWS_ADMINSSL=yes
OPENLSWS_ADMINPORT=7080
USE_LSPHP7=yes
DEFAULT_TMP_DIR=/run/openlitespeed
PID_FILE=/run/openlitespeed/openlitespeed.pid
OPENLSWS_EXAMPLEPORT=8088

#You can set password here
OPENLSWS_PASSWORD=123456
END

    # shellcheck source=/dev/null
    source dist/ols.conf

    mv dist/install.sh dist/_in.sh

    function makedir {
        for arg; do
            mkdir -pv "$SERVERROOT/$arg"
        done
    }

    # shellcheck disable=SC2329
    function cpdir {
        for arg; do
            cp -R "$arg/"* "$SERVERROOT/$arg/"
        done
    }

    makedir autoupdate logs tmp/ocspcache admin/tmp admin/logs admin/fcgi-bin cachedata gdata cgid admin/cgid/secret Example/logs Example/fcgi-bin

    cp -a "$cur_dir/php-src/$lsphp_bin" dist/bin/ols_php

    cd dist || exit

    sed -e "s/%ADMIN_PORT%/$OPENLSWS_ADMINPORT/" admin/conf/admin_config.conf.in >admin/conf/admin_config.conf
    sed -e "s/%USER%/$OPENLSWS_USER/" -e "s/%GROUP%/$OPENLSWS_GROUP/" -e "s#%DEFAULT_TMP_DIR%#$DEFAULT_TMP_DIR#" -e "s/%ADMIN_EMAIL%/$OPENLSWS_EMAIL/" -e "s/%HTTP_PORT%/$OPENLSWS_EXAMPLEPORT/" -e "s/%RUBY_BIN%/${RUBY_PATH:-}/" conf/httpd_config.conf.in >conf/httpd_config.conf

    sed "s:%LSWS_CTRL%:$SERVERROOT/bin/lswsctrl:" admin/misc/lsws.rc.in >admin/misc/lsws.rc
    sed "s:%LSWS_CTRL%:$SERVERROOT/bin/lswsctrl:" admin/misc/lsws.rc.gentoo.in >admin/misc/lsws.rc.gentoo
    sed "s:%LSWS_CTRL%:$SERVERROOT/bin/lswsctrl:" admin/misc/lshttpd.service.in >admin/misc/lshttpd.service

    ln -sf html.open admin/html
    ln -sf openlitespeed bin/lshttpd
    ln -sf openlitespeed bin/litespeed

    echo "PIDFILE=/run/openlitespeed/openlitespeed.pid" >bin/lsws_env
    echo "GRACEFUL_PIDFILE=/run/openlitespeed/graceful.pid" >>bin/lsws_env

    cd .. || exit

    cp -a dist/* "$SERVERROOT"

    rm -rfv "$SERVERROOT"/logs "$SERVERROOT"/admin/logs

    ln -s ../bin/ols_php "$SERVERROOT"/fcgi-bin/lsphp
    ln -s ../../bin/ols_php "$SERVERROOT"/admin/fcgi-bin/admin_php

    ENCRYPT_PASS=$("$SERVERROOT/admin/fcgi-bin/admin_php" -q "$SERVERROOT/admin/misc/htpasswd.php" "$OPENLSWS_PASSWORD")
    echo "$OPENLSWS_ADMIN:$ENCRYPT_PASS" >"$SERVERROOT/admin/conf/htpasswd"

    if [[ -x "$SERVERROOT"/admin/misc/create_admin_keypair.sh ]]; then
        "$SERVERROOT"/admin/misc/create_admin_keypair.sh
    fi
    #"$SERVERROOT"/admin/misc/lscmctl --update-lib

    ####################################################
}

pkg_post_install() {
    cd "$UNY_PKG_DIR" || exit 1
    getent group unyweb >/dev/null || groupadd unyweb
    local unyweb_gid
    unyweb_gid="$(getent group unyweb | cut -d: -f3)"
    getent passwd unyweb >/dev/null || useradd -g "$unyweb_gid" -d /uny/home/unyweb -r -s /sbin/nologin unyweb
    usermod -a -G unyweb unyweb || true
    getent passwd lsadm >/dev/null || useradd -M -r -s /sbin/nologin lsadm

    rm -rf /tmp/lshttpd

    if [[ ! -d /uny/etc/openlitespeed ]]; then
        mkdir -pv /uny/etc/openlitespeed/admin
        [[ -d conf ]] && cp -av conf /uny/etc/openlitespeed
        [[ -d admin/conf ]] && cp -av admin/conf /uny/etc/openlitespeed/admin
    fi

    if [[ ! -L conf && -d conf ]]; then
        rm -rf conf_bak admin/conf_bak
        mv conf conf_bak
        mv admin/conf admin/conf_bak
        ln -sfvn /uny/etc/openlitespeed/conf conf
        ln -sfvn /uny/etc/openlitespeed/admin/conf admin/conf
    fi

    mkdir -pv /var/log/openlitespeed/{admin,logs} /var/log/openlitespeed/admin/logs /var/www
    if [[ ! -L logs ]]; then
        ln -sfvn /var/log/openlitespeed/logs logs
        ln -sfvn /var/log/openlitespeed/admin/logs admin/logs
    fi

    chgrp unyweb admin/tmp admin/cgid cgid || true
    chmod g+x admin/tmp admin/cgid cgid || true
    chown root:root autoupdate tmp cachedata gdata Example || true
    chown root:unyweb logs admin/logs || true
    chown unyweb:unyweb tmp/ocspcache cachedata autoupdate tmp || true
    chmod 755 autoupdate tmp cachedata gdata Example || true
    chmod 750 logs admin/logs admin/conf || true
    chown -R root:root admin lsrecaptcha fcgi-bin add-ons Example bin || true
    chown -R lsadm:lsadm conf share/autoindex admin/conf admin/tmp || true
    chmod -R 644 admin/cgid/secret || true
    chmod -R 555 admin lsrecaptcha fcgi-bin bin || true
    chmod -R 755 admin/tmp admin/conf admin/cgid cgid Example || true
    chmod -R 644 add-ons share/autoindex docs || true
    chmod -R 600 conf || true

    if [[ -f admin/misc/lshttpd.service ]]; then
        mkdir -p /etc/systemd/system
        cp -a admin/misc/lshttpd.service /etc/systemd/system/uny-openlitespeed.service
        sed "s|.*Alias=.*||g" -i /etc/systemd/system/uny-openlitespeed.service
        sed -e '/\[Install\]/a\' -e 'Alias=ols.service openlitespeed.service litespeed.service httpd.service apache2.service' -i /etc/systemd/system/uny-openlitespeed.service
        if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
            systemctl daemon-reload || true
            systemctl enable uny-openlitespeed || true
            systemctl restart uny-openlitespeed || true
        fi
    fi
}
