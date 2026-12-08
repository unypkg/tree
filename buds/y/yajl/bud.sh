#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="yajl"
pkggit="https://github.com/lloyd/yajl.git refs/tags/*"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "cmake")

pkg_fetch() {

    ### Get version info from git remote
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "/[0-9.]+$" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "/[0-9.].*" | sed "s|/||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"

    version_details


    git_clone_source_repo

    #cd "$pkgname" || exit
    #./autogen.sh
    #cd /uny/sources || exit
    archiving_source
}

pkg_build() {
    sed -i '/GET_TARGET_PROPERTY.*LOCATION/Id; /copy_if_different.*binPath/Id' reformatter/CMakeLists.txt verify/CMakeLists.txt
    mkdir -p build
    cd build || exit
    cmake -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_INSTALL_PREFIX=/uny/pkg/"$pkgname"/"$pkgver" -DCMAKE_C_FLAGS="-fPIC" ..
    make -j"$(nproc)"
    make install
    cd .. || exit

    ####################################################
}
