#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="mariadb"

uny_bdeps=("glibc" "linux-api-headers" "cmake" "libxml2" "pcre2" "libevent" "openssl" "curl" "boost" "fmt" "procps" "liburing" "lz4" "jemalloc" "ncurses" "systemd" "git")

pkg_build() {
    git config --global --add safe.directory '*'
    mkdir build
    cd build || exit

    local ncurses_path libxml2_path pcre2_path liburing_path
    ncurses_path="$(uny_latest_pkg_dir ncurses)"
    libxml2_path="$(uny_latest_pkg_dir libxml2)"
    pcre2_path="$(uny_latest_pkg_dir pcre2)"
    liburing_path="$(uny_latest_pkg_dir liburing)"

    export CFLAGS="-I${ncurses_path}/include/ncursesw -I${pcre2_path}/include" #-I${liburing_path}/include
    export CXXFLAGS="${CFLAGS}"

    cmake -D CMAKE_BUILD_TYPE=Release \
        -D CURSES_LIBRARY="${ncurses_path}/lib/libncursesw.so" \
        -D CURSES_INCLUDE_PATH="${ncurses_path}/include/ncursesw" \
        -D BUILD_CONFIG=mysql_release \
        -D WITH_LIBFMT=system \
        -W no-dev \
        -D WITH_PCRE=system \
        -D PCRE_LIBRARY_DIRS="${pcre2_path}"/lib \
        -D PCRE_INCLUDE_DIRS="${pcre2_path}"/include \
        -D CMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" \
        -D CURSES_INCLUDE_PATH="${ncurses_path}"/include/ncursesw \
        -D LIBXML2_INCLUDE_DIR="${libxml2_path}"/include \
        -D WITH_URING=ON \
        -D URING_LIBRARIES="${liburing_path}"/lib/liburing.so \
        -D URING_INCLUDE_DIRS="${liburing_path}"/include \
        -D GRN_LOG_PATH=/var/log/groonga.log \
        -D MYSQL_UNIX_ADDR=/run/mysqld/mysqld.sock \
        -D MYSQL_DATADIR=/var/lib/mysql \
        -D INSTALL_SYSCONFDIR=/uny/etc/mariadb \
        -D DEFAULT_CHARSET=utf8mb4 \
        -D CONC_DEFAULT_CHARSET=utf8mb4 \
        -D DEFAULT_COLLATION=utf8mb4_unicode_ci \
        -D ENABLED_LOCAL_INFILE=ON \
        -D PLUGIN_EXAMPLE=NO \
        -D PLUGIN_FEDERATED=NO \
        -D PLUGIN_FEEDBACK=NO \
        -D WITH_EMBEDDED_SERVER=ON \
        -D WITH_EXTRA_CHARSETS=complex \
        -D WITH_JEMALLOC=ON \
        -D WITH_LIBWRAP=OFF \
        -D WITH_READLINE=ON \
        -D WITH_SSL=system \
        -D WITH_UNIT_TESTS=OFF \
        -D CONC_WITH_UNIT_TESTS=OFF \
        -D WITH_ZLIB=system \
        -D SKIP_TESTS=ON \
        -D TOKUDB_OK=0 \
        -D WITH_COMMENT="unypkg" \
        -D INSTALL_MYSQLTESTDIR="" \
        -D INSTALL_SQLBENCHDIR="" \
        -D PLUGIN_AUTH_PAM=NO \
        -D PLUGIN_AWS_KEY_MANAGEMENT=NO \
        -D WITH_SYSTEMD=yes \
        -D WITH_SBOM=OFF \
        ..

    #    -D WITHOUT_CLIENTLIBS=YES \

    make -j"$(nproc)"
    make -j"$(nproc)" install

    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"/etc
    cp -a /uny/etc/mariadb/* /uny/pkg/"$pkgname"/"$pkgver"/etc
    sed "s|/etc/my.cnf.d|/uny/etc/mariadb/my.cnf.d|" -i /uny/pkg/"$pkgname"/"$pkgver"/etc/my.cnf

    sed "s|# OOMScoreAdjust=.*|OOMScoreAdjust=-900|" -i /uny/pkg/"$pkgname"/"$pkgver"/support-files/systemd/mariadb.service
    sed "s|Restart=on-abort|Restart=on-abnormal|" -i /uny/pkg/"$pkgname"/"$pkgver"/support-files/systemd/mariadb.service

    ####################################################
}

pkg_post_install() {
    cd "$UNY_PKG_DIR" || exit 1
    getent group mysql >/dev/null || groupadd -r mysql
    getent passwd mysql >/dev/null || useradd -c "MySQL Server" -d /var/lib/mysql -g mysql -s /bin/false -r mysql

    if [[ -f support-files/systemd/mariadb.service ]]; then
        mkdir -p /etc/systemd/system
        cp -a support-files/systemd/mariadb.service /etc/systemd/system/uny-mariadb.service
        # shellcheck disable=SC1003
        sed -e '/\[Install\]/a\' -e 'Alias=mariadb.service mysqld.service mysql.service mdb.service' -i /etc/systemd/system/uny-mariadb.service
        # shellcheck disable=SC1003
        sed -e '/ExecStart=/a\' -e 'RuntimeDirectory=mysqld' -i /etc/systemd/system/uny-mariadb.service
        if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
            systemctl daemon-reload || true
        fi
    fi

    install -v -dm 755 -o mysql -g mysql /uny/etc/mariadb /uny/etc/mariadb/my.cnf.d
    [[ -f etc/my.cnf ]] && cp -a etc/my.cnf /uny/etc/mariadb

    if [[ ! -s /uny/etc/mariadb/my.cnf.d/00-base.cnf ]]; then
        cat >/uny/etc/mariadb/my.cnf.d/00-base.cnf <<"EOF"
[client]
port            = 3306
socket          = /run/mysqld/mysqld.sock

[mysqld]
port            = 3306
socket          = /run/mysqld/mysqld.sock
datadir         = /var/lib/mysql
EOF
    fi

    if [[ ! -d /var/lib/mysql/mysql && -x scripts/mariadb-install-db ]]; then
        install -v -dm 755 -o mysql -g mysql /var/lib/mysql
        scripts/mariadb-install-db --basedir="$UNY_PKG_DIR" --datadir=/var/lib/mysql --user=mysql
    fi

    [[ -d /run/mysqld ]] || install -v -m755 -o mysql -g mysql -d /run/mysqld

    if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
        systemctl enable uny-mariadb || true
        systemctl start uny-mariadb || true
    fi
}
