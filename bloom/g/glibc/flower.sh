#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="glibc"

uny_bdeps=("linux-api-headers")

pkg_build() {
    # glibc's ld.so asserts info[DT_RPATH] == NULL; drop staged GCC specs rpath injection
    rm -f /uny/build/"$pkgname"/deps/lib/specs

    local _pydir
    _pydir="$(uny_latest_pkg_dir python 2>/dev/null || true)"
    if [[ -n "$_pydir" && -d "${_pydir}/bin" ]]; then
        PATH="${_pydir}/bin:$PATH"
    fi
    export PATH

    sed '/width -=/s/workend - string/number_length/' \
        -i stdio-common/vfprintf-process-arg.c

    mkdir -v build
    cd build || exit

    echo "rootsbindir=/uny/pkg/$pkgname/$pkgver/sbin" >configparms

    # Check how to automatically determin kernel version for this to automate future versions
    ../configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-werror \
        --enable-kernel=5.15 \
        --enable-stack-protector=strong \
        --disable-nscd \
        ac_cv_prog_MSGFMT= \
        libc_cv_slibdir=/uny/pkg/"$pkgname"/"$pkgver"/lib

    make -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        make -j"$(nproc)" check
    fi

    # shellcheck disable=SC2016
    sed '/test-installation/s@$(PERL)@echo not running@' -i ../Makefile

    make install

    sed "s|^RTLDLIST=.*|RTLDLIST=\"/uny/pkg/$pkgname/$pkgver/lib/ld-linux-x86-64.so.2\"|" -i /uny/pkg/"$pkgname"/"$pkgver"/bin/ldd

    uny_register_paths

    cp -v ../nscd/nscd.conf /etc/nscd.conf
    mkdir -pv /var/cache/nscd

    mkdir -pv /uny/pkg/"$pkgname"/"$pkgver"/lib/locale

    uny_env_paths

    local localedef_bin="/uny/pkg/$pkgname/$pkgver/bin/localedef"
    "$localedef_bin" -i POSIX -f UTF-8 C.UTF-8 2>/dev/null || true
    "$localedef_bin" -i cs_CZ -f UTF-8 cs_CZ.UTF-8
    "$localedef_bin" -i de_DE -f ISO-8859-1 de_DE
    "$localedef_bin" -i de_DE@euro -f ISO-8859-15 de_DE@euro
    "$localedef_bin" -i de_DE -f UTF-8 de_DE.UTF-8
    "$localedef_bin" -i el_GR -f ISO-8859-7 el_GR
    "$localedef_bin" -i en_GB -f ISO-8859-1 en_GB
    "$localedef_bin" -i en_GB -f UTF-8 en_GB.UTF-8
    "$localedef_bin" -i en_HK -f ISO-8859-1 en_HK
    "$localedef_bin" -i en_PH -f ISO-8859-1 en_PH
    "$localedef_bin" -i en_US -f ISO-8859-1 en_US
    "$localedef_bin" -i en_US -f UTF-8 en_US.UTF-8
    "$localedef_bin" -i es_ES -f ISO-8859-15 es_ES@euro
    "$localedef_bin" -i es_MX -f ISO-8859-1 es_MX
    "$localedef_bin" -i fa_IR -f UTF-8 fa_IR
    "$localedef_bin" -i fr_FR -f ISO-8859-1 fr_FR
    "$localedef_bin" -i fr_FR@euro -f ISO-8859-15 fr_FR@euro
    "$localedef_bin" -i fr_FR -f UTF-8 fr_FR.UTF-8
    "$localedef_bin" -i is_IS -f ISO-8859-1 is_IS
    "$localedef_bin" -i is_IS -f UTF-8 is_IS.UTF-8
    "$localedef_bin" -i it_IT -f ISO-8859-1 it_IT
    "$localedef_bin" -i it_IT -f ISO-8859-15 it_IT@euro
    "$localedef_bin" -i it_IT -f UTF-8 it_IT.UTF-8
    "$localedef_bin" -i ja_JP -f EUC-JP ja_JP
    "$localedef_bin" -i ja_JP -f SHIFT_JIS ja_JP.SJIS 2>/dev/null || true
    "$localedef_bin" -i ja_JP -f UTF-8 ja_JP.UTF-8
    "$localedef_bin" -i nl_NL@euro -f ISO-8859-15 nl_NL@euro
    "$localedef_bin" -i ru_RU -f KOI8-R ru_RU.KOI8-R
    "$localedef_bin" -i ru_RU -f UTF-8 ru_RU.UTF-8
    "$localedef_bin" -i se_NO -f UTF-8 se_NO.UTF-8
    "$localedef_bin" -i ta_IN -f UTF-8 ta_IN.UTF-8
    "$localedef_bin" -i tr_TR -f UTF-8 tr_TR.UTF-8
    "$localedef_bin" -i zh_CN -f GB18030 zh_CN.GB18030
    "$localedef_bin" -i zh_HK -f BIG5-HKSCS zh_HK.BIG5-HKSCS
    "$localedef_bin" -i zh_TW -f UTF-8 zh_TW.UTF-8

    cat >/etc/nsswitch.conf <<"EOF"
# Begin /etc/nsswitch.conf

passwd: files
group: files
shadow: files

hosts: files dns
networks: files

protocols: files
services: files
ethers: files
rpc: files

# End /etc/nsswitch.conf
EOF

    cd ../_tzdata || exit 1

    ZONEINFO=/uny/pkg/$pkgname/$pkgver/share/zoneinfo
    mkdir -pv "$ZONEINFO"/{posix,right}

    for tz in etcetera southamerica northamerica europe africa antarctica \
        asia australasia backward; do
        zic -L /dev/null -d "$ZONEINFO" ${tz}
        zic -L /dev/null -d "$ZONEINFO"/posix ${tz}
        zic -L leapseconds -d "$ZONEINFO"/right ${tz}
    done

    cp -v zone.tab zone1970.tab iso3166.tab "$ZONEINFO"
    zic -d "$ZONEINFO" -p America/New_York
    unset ZONEINFO

    ln -sfv /uny/pkg/"$pkgname"/"$pkgver"/share/zoneinfo/Europe/Berlin /etc/localtime
}
