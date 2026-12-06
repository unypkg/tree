#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="util-linux"
pkggit="https://github.com/util-linux/util-linux.git refs/tags/v[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|v||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details

    # Release package no matter what:
    echo "newer" >release-"$pkgname"

    git_clone_source_repo

    #cd "$pkg_git_repo_dir" || exit
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./autogen.sh

    #sed -i '/test_mkfds/s/^/#/' tests/helpers/Makemodule.am

    ./configure ADJTIME_PATH=/var/lib/hwclock/adjtime \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --runstatedir=/run \
        --disable-chfn-chsh \
        --disable-login \
        --disable-nologin \
        --disable-su \
        --disable-setpriv \
        --disable-runuser \
        --disable-pylibmount \
        --disable-liblastlog2 \
        --disable-eject \
        --disable-static \
        --without-python \
        --without-systemd \
        --without-systemdsystemunitdir \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/util-linux

    make -j"$(nproc)"

    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        touch /etc/fstab
        chown -R tester .
        su tester -c "make -k -j$(nproc) check"
        chown -R root:root .
    fi
    make install

    ####################################################
}
