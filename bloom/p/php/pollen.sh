#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="php"

pkggit="https://github.com/php/php-src.git refs/tags/php-*"

tag_filter="php-${php_series:-}[0-9.]*$"

gitdepth="--depth=1"

pkg_prepare_source() {
    cd /uny/sources/php-src || exit 1

    local ext
    for ext in imagick apcu redis; do
        wget -O "${ext}.tgz" "https://pecl.php.net/get/${ext}"
        mkdir -p "ext/${ext}"
        tar -zxf "${ext}.tgz" --strip-components=1 -C "ext/${ext}/"
        rm -f "${ext}.tgz"
    done

    git clone --depth=1 https://github.com/igbinary/igbinary.git ext/igbinary
    rm -rf ext/igbinary/.git

    # PHP 8.6+ removed the unused params argument from php_verror() and EMPTY_SWITCH_DEFAULT_CASE()
    if grep -q 'php_verror(const char \*docref, int type,' main/php.h 2>/dev/null; then
        sed -i 's/php_verror(NULL, "", verbosity, format, args);/php_verror(NULL, verbosity, format, args);/' ext/apcu/apc.c
        sed -i 's/EMPTY_SWITCH_DEFAULT_CASE()/ZEND_UNREACHABLE();/g' ext/apcu/*.c
    fi

    cd /uny/sources || exit 1
    mv -v php-src php
    pkg_git_repo_dir="php"
}
