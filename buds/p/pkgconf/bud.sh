#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="pkgconf"
pkggit="https://github.com/pkgconf/pkgconf refs/tags/pkgconf-[0-9.]*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "gcc")

pkg_fetch() {
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "pkgconf-[0-9]([.0-9]+)+$" | tail -n 1)"
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=3 | sed "s|pkgconf-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    version_details
    echo "newer" >"release-$pkgname"
    git_clone_source_repo
    cd "$pkg_git_repo_dir" || exit 1
    autoreconf -i
    cd /uny/sources || exit 1
    archiving_source
}

pkg_build() {
    unset LD_RUN_PATH

    ./configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --disable-static \
        --docdir=/uny/pkg/"$pkgname"/"$pkgver"/share/doc/pkgconf

    make -j"$(nproc)"
    make install

    ln -sfv pkgconf /uny/pkg/"$pkgname"/"$pkgver"/bin/pkg-config
    ln -sfv pkgconf.1 /uny/pkg/"$pkgname"/"$pkgver"/share/man/man1/pkg-config.1

    ####################################################
}
