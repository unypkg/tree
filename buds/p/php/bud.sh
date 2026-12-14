#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="php"
pkggit="https://github.com/php/php-src.git refs/tags/php-*"
tag_filter="php-${php_series:-}[0-9.]*$"
gitdepth="--depth=1"

uny_bdeps=(
    "glibc" "linux-api-headers" "gcc" "pkgconf" "perl" "autoconf" "bison"
    "zlib" "bzip2" "gmp" "ncurses" "readline" "gettext"
    "openssl" "re2c" "icu" "curl" "libpng" "libwebp" "libjpeg-turbo"
    "freetype" "libgd" "imagemagick" "pcre2" "libxml2" "libxslt"
    "libexif" "libzip" "oniguruma" "argon2" "sqlite"
)

pkg_prepare_source() {
    cd /uny/sources/php-src || exit 1

    local ext
    for ext in imagick igbinary apcu redis; do
        wget -O "${ext}.tgz" "https://pecl.php.net/get/${ext}"
        mkdir -p "ext/${ext}"
        tar -zxf "${ext}.tgz" --strip-components=1 -C "ext/${ext}/"
        rm -f "${ext}.tgz"
    done

    # PHP 8.6+ removed the unused params argument from php_verror() and EMPTY_SWITCH_DEFAULT_CASE()
    if grep -q 'php_verror(const char \*docref, int type,' main/php.h 2>/dev/null; then
        sed -i 's/php_verror(NULL, "", verbosity, format, args);/php_verror(NULL, verbosity, format, args);/' ext/apcu/apc.c
        sed -i 's/EMPTY_SWITCH_DEFAULT_CASE()/ZEND_UNREACHABLE();/g' ext/apcu/*.c
    fi

    cd /uny/sources || exit 1
    mv -v php-src php
    pkg_git_repo_dir="php"
}

pkg_build() {
    find /uny/pkg/*/*/lib -maxdepth 1 -name '*.la' -delete 2>/dev/null || true
    local major_ver="${pkgver%%.*}"
    if [[ "${major_ver:-0}" -ge 8 ]]; then
        export CPPFLAGS="-Dphp_strtolower=zend_str_tolower"
        if ! grep -rq 'define XtOffsetOf' Zend/ main/ 2>/dev/null; then
            export CPPFLAGS="${CPPFLAGS} -DXtOffsetOf=offsetof"
        fi
    else
        export CFLAGS="${CFLAGS:-} -O2 -std=gnu17 -DATTRIBUTE_UNUSED= -Wno-incompatible-pointer-types -Wno-implicit-function-declaration -Wno-int-conversion"
        export CXXFLAGS="${CXXFLAGS:-} -O2 -std=c++17"
        export CPPFLAGS="${CPPFLAGS:-} -DATTRIBUTE_UNUSED="
    fi
    echo "=== DEBUG BISON ==="
    command -v bison || true
    ls -la "$(command -v bison)" || true
    bison --version || true
    echo "=== END DEBUG BISON ==="

    local libintl_header_dir readline_dir bzip2_dir argon2_dir imagick_dir gettext_dir
    libintl_header_dir="$(uny_latest_pkg_dir glibc)"
    sed "s|PHP_GETTEXT /usr/local|PHP_GETTEXT ${libintl_header_dir} /usr/local|" -i ext/gettext/config.m4

    ./buildconf --force

    readline_dir="$(uny_latest_pkg_dir readline)"
    bzip2_dir="$(uny_latest_pkg_dir bzip2)"
    argon2_dir="$(uny_latest_pkg_dir argon2)"
    imagick_dir="$(uny_latest_pkg_dir imagemagick)"
    gettext_dir="$(uny_latest_pkg_dir gettext)"
    local small_pkgver
    small_pkgver="$(echo "$pkgver" | cut -d. -f1,2)"

    if [[ -f "${imagick_dir}/bin/MagickWand-config" ]]; then
        sed -i "s|/uny/pkg/pkgconf/[^/\"']*/bin/pkg-config|$(command -v pkg-config)|g" "${imagick_dir}/bin/MagickWand-config"
    fi

    local openssl_flag="--with-openssl"
    local igbinary_flags=("--enable-igbinary" "--enable-apcu-igbinary" "--enable-redis-igbinary")
    if [[ "${pkgver%%.*}" -lt 8 ]]; then
        openssl_flag="--without-openssl"
    fi
    if grep -q 'php_verror(const char \*docref, int type,' main/php.h 2>/dev/null; then
        igbinary_flags=()
    fi

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --with-config-file-path=/uny/etc/php/"$small_pkgver" \
        --sysconfdir=/uny/etc/php/"$small_pkgver" \
        --enable-fpm \
        --enable-embed=shared \
        --with-fpm-user=unyphp \
        --with-fpm-group=unyweb \
        --with-gettext="${gettext_dir}" \
        --with-readline="${readline_dir}" \
        --disable-cgi \
        --disable-phpdbg \
        --enable-sockets \
        --with-sqlite3 \
        --with-pdo-sqlite \
        --enable-apcu \
        --with-mysqli=mysqlnd \
        --with-mysql-sock=/run/mysqld/mysqld.sock \
        --with-pdo-mysql \
        --enable-ctype \
        "$openssl_flag" \
        --with-curl \
        --enable-exif \
        --enable-mbstring \
        --with-zip \
        --with-bz2="${bzip2_dir}" \
        --enable-bcmath \
        --with-jpeg \
        --with-webp \
        --enable-intl \
        --enable-pcntl \
        --with-gmp \
        --with-password-argon2="${argon2_dir}" \
        --with-zlib \
        --with-freetype \
        --enable-soap \
        --enable-gd \
        --with-imagick="${imagick_dir}" \
        --enable-redis=shared \
        "${igbinary_flags[@]}" \
        --enable-opcache || {
        echo "=== PHP config.log error ===" >&2
        grep -B 3 -A 12 "error:\|cannot\|not found\|conftest.c" config.log | head -n 60 >&2 || true
        echo "=== cc diag ===" >&2
        command -v cc >&2 || true
        echo 'int main(void){return 0;}' | cc -x c - -o /tmp/php_cc_test 2>&1 >&2 || true
        rm -f /tmp/php_cc_test
        exit 1
    }

    make -j"$(nproc)"
    make install

    install -D -m644 sapi/fpm/php-fpm.service /uny/pkg/"$pkgname"/"$pkgver"/etc/php-fpm.service
    cp -a php.ini* /uny/pkg/"$pkgname"/"$pkgver"/etc/
    if [[ -d /uny/etc/php/"$small_pkgver" ]]; then
        cp -an /uny/etc/php/"$small_pkgver"/. /uny/pkg/"$pkgname"/"$pkgver"/etc/
    fi
}

pkg_post_install() {
    cd "$UNY_PKG_DIR" || exit 1
    local small_pkgver
    small_pkgver="$(basename "$UNY_PKG_DIR" | cut -d. -f1,2)"

    mkdir -pv /uny/etc/php/"$small_pkgver"/php-fpm.d

    if [[ ! -f /uny/etc/php/"$small_pkgver"/php.ini && -f etc/php.ini-production ]]; then
        cp -a etc/php.ini-production /uny/etc/php/"$small_pkgver"/php.ini
    fi
    if [[ ! -f /uny/etc/php/"$small_pkgver"/php-fpm.conf && -f etc/php-fpm.conf.default ]]; then
        cp -a etc/php-fpm.conf.default /uny/etc/php/"$small_pkgver"/php-fpm.conf
    fi

    local conf_files=(/uny/etc/php/"$small_pkgver"/php-fpm.d/*.conf)
    if [[ ! -f "${conf_files[0]}" && -f etc/php-fpm.d/www.conf.default ]]; then
        cp -a etc/php-fpm.d/www.conf.default /uny/etc/php/"$small_pkgver"/php-fpm.d/www.conf
    fi

    getent group unyweb >/dev/null || groupadd --system unyweb
    if ! getent passwd unyphp >/dev/null; then
        useradd --system --gid unyweb --shell /bin/false --no-create-home --comment "PHP-FPM service user" unyphp || true
    elif ! id -nG unyphp | grep -qw unyweb; then
        usermod -g unyweb unyphp
    fi
    chown -R unyphp:unyweb /uny/etc/php/"$small_pkgver"

    if [[ -f etc/php-fpm.service ]]; then
        mkdir -p /etc/systemd/system
        cp -a etc/php-fpm.service /etc/systemd/system/uny-php"$small_pkgver"-fpm.service
        sed -e '/\[Install\]/a\' -e 'Alias=php'"$small_pkgver"'-fpm.service' -i /etc/systemd/system/uny-php"$small_pkgver"-fpm.service
        sed -e '/\[Install\]/a\' -e 'Alias=php'"${small_pkgver//./}"'.service' -i /etc/systemd/system/uny-php"$small_pkgver"-fpm.service
        if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
            systemctl daemon-reload || true
        fi
    fi
}
