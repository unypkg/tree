#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="xorg"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "python" "libxml2" "libxslt" "ninja")

pkg_fetch() {
    #pkggit="https://github.com/xorg/xorg.git refs/tags/*"

    ### Get version info from git remote
    # shellcheck disable=SC2086
    #latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "v[0-9.]+$" | tail --lines=1)"
    glibc_dir=(/uny/pkg/glibc/*)
    latest_ver="$(basename "${glibc_dir[0]}")"
    latest_ver="${latest_ver%-*}"
    latest_commit_id="$latest_ver"

    version_details


    #git_clone_source_repo

    mkdir -pv xorg/{util,proto,lib}

    # ulti-macros
    cd xorg/util || exit
    git_repo="https://gitlab.freedesktop.org/xorg/util/macros.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "util-macros-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"
    cd /uny/sources || exit

    # xorgproto
    cd xorg/proto || exit
    git_repo="https://gitlab.freedesktop.org/xorg/proto/xorgproto.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "xorgproto-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"

    # xcbproto
    git_repo="https://gitlab.freedesktop.org/xorg/proto/xcbproto.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "xcb-proto-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"
    cd /uny/sources || exit

    # libxdmcp
    cd xorg/lib || exit
    git_repo="https://gitlab.freedesktop.org/xorg/lib/libxdmcp.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "libXdmcp-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"

    # libxau
    git_repo="https://gitlab.freedesktop.org/xorg/lib/libxau.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "libXau-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"

    # libxcb
    git_repo="https://gitlab.freedesktop.org/xorg/lib/libxcb.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "libxcb-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"

    # libxtrans
    git_repo="https://gitlab.freedesktop.org/xorg/lib/libxtrans.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "xtrans-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"

    # libx11
    git_repo="https://gitlab.freedesktop.org/xorg/lib/libx11.git"
    git_tag="$(git ls-remote --refs --tags --sort="v:refname" "$git_repo" | grep -E "libX11-[0-9.]+$" | tail -n1 | sed "s|.*/||")"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$git_tag" "$git_repo"
    cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    #pkgname="xorg"
gitdepth="--depth=1"
    #pkgver=2.39
    #get_env_var_values
    #get_include_paths

    export XORG_PREFIX=/uny/pkg/"$pkgname"/"$pkgver"
    local -a xorg_config=(
        --prefix="$XORG_PREFIX"
        --sysconfdir=/etc/uny
        --localstatedir=/var/uny
        --disable-static
    )

    cd util/macros || exit
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}"
    make install
    get_pkgconfig_paths
    cd ../.. || exit

    cd proto/xorgproto || exit
    command -v meson >/dev/null 2>&1 || { python3 -m venv /tmp/meson && /tmp/meson/bin/pip install -q meson && export PATH="/tmp/meson/bin:$PATH"; }
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}"
    mkdir build
    cd build || exit
    meson setup --prefix="$XORG_PREFIX" ..
    ninja
    ninja install
    get_pkgconfig_paths
    cd ../../.. || exit

    cd lib/libxdmcp || exit
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}"
    make -j"$(nproc)"
    make -j"$(nproc)" install
    get_pkgconfig_paths
    cd ../.. || exit

    cd proto/xcbproto || exit
    autoreconf -v --install || exit 1
    PYTHON=python3 ./configure "${xorg_config[@]}"
    make install
    get_pkgconfig_paths
    cd ../.. || exit

    cd lib/libxau || exit
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}"
    make -j"$(nproc)"
    make -j"$(nproc)" install
    get_pkgconfig_paths
    cd ../.. || exit

    cd lib/libxcb || exit
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}" \
        --without-doxygen
    LC_ALL=en_US.UTF-8 make -j"$(nproc)"
    make -j"$(nproc)" install
    get_pkgconfig_paths
    cd ../.. || exit

    cd lib/libxtrans || exit
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}"
    make -j"$(nproc)"
    make -j"$(nproc)" install
    get_pkgconfig_paths
    cd ../.. || exit

    cd lib/libx11 || exit
    autoreconf -v --install || exit 1
    ./configure "${xorg_config[@]}"
    make -j"$(nproc)"
    make -j"$(nproc)" install
    get_pkgconfig_paths
    cd ../.. || exit

    ####################################################
}
