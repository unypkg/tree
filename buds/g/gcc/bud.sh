#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="gcc"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "zlib" "zstd" "gmp" "mpfr" "mpc" "binutils")
uny_rdeps=("glibc:dev")

uny_lib_splits="
lib-gcc:    lib/libgcc_s.so*
lib-stdcxx: lib/libstdc++.so*
lib-gomp:   lib/libgomp.so*
lib-atomic: lib/libatomic.so*
"

pkg_fetch() {
    if [[ -n "${LFS_GCC_VER:-}" ]]; then
        gcc_major="${LFS_GCC_VER%%.*}"
        pkggit="https://gcc.gnu.org/git/gcc.git refs/tags/releases/gcc-${gcc_major}.*"
        # shellcheck disable=SC2086
        latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "releases/gcc-${gcc_major}\.[0-9]+\.[0-9]+$" | tail --lines=1)"
        if [[ -z "$latest_head" ]]; then
            pkggit="https://gcc.gnu.org/git/gcc.git refs/tags/releases/gcc-${LFS_GCC_VER}"
            # shellcheck disable=SC2086
            latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | tail --lines=1)"
        fi
    else
        pkggit="https://gcc.gnu.org/git/gcc.git refs/tags/releases/gcc-*"
        # shellcheck disable=SC2086
        latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "releases/gcc-[0-9]+\.[0-9]+\.[0-9]+$" | tail --lines=1)"
    fi
    latest_ver="$(echo "$latest_head" | cut --delimiter='/' --fields=4 | sed "s|gcc-||")"
    latest_commit_id="$(echo "$latest_head" | cut --fields=1)"
    pkggit="https://gcc.gnu.org/git/gcc.git refs/tags/releases/gcc-${latest_ver}"
    version_details
    git_clone_source_repo
    archiving_source
}

pkg_build() {
    case $(uname -m) in
    x86_64)
        sed -e '/m64=/s/lib64/lib/' \
            -i.orig gcc/config/i386/t-linux64
        ;;
    esac

    # Change dynamic linker definition in source code
    glibc_dir=(/uny/pkg/glibc/*/lib)
    glibc_dir_fixed="${glibc_dir//\//\\\/}"
    sed -e "s|lib64|lib|" -e "s|libx32|lib|" -e "/GLIBC_DYNAMIC_LINKER/s/\/lib/$glibc_dir_fixed/" -i gcc/config/i386/linux64.h gcc/config/i386/linux.h
    cat gcc/config/i386/linux64.h gcc/config/i386/linux.h

    mkdir -p /usr
    ln -sfn "/uny/build/${pkgname}/deps/include" /usr/include
    unset C_INCLUDE_PATH CPLUS_INCLUDE_PATH

    mkdir -v build
    cd build || exit

    ../configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        LD=ld \
        LDFLAGS_FOR_TARGET="-Wl,-rpath,/uny/pkg/${pkgname}/${pkgver}/lib" \
        --enable-languages=c,c++ \
        --enable-default-pie \
        --enable-default-ssp \
        --disable-multilib \
        --disable-bootstrap \
        --disable-fixincludes \
        --with-system-zlib \
        --with-linker-hash-style=gnu

    make -j"$(nproc)"

    if [[ "${UNY_RUN_TESTS:-no}" == "yes" ]]; then
        ulimit -s 32768
        chown -R tester .
        su tester -c "PATH=$PATH LD_LIBRARY_PATH=$build_deps/lib make -k -j$(nproc) check"
        chown -R root:root .
    fi

    make install

    gcc_upstream="${pkgver%-*}"
    ln -svf gcc /uny/pkg/gcc/"$pkgver"/bin/cc
    ln -svrf /uny/pkg/gcc/"$pkgver"/bin/cpp /uny/pkg/"$pkgname"/"$pkgver"/lib
    mkdir -pv /uny/pkg/binutils/*/lib/bfd-plugins
    ln -sfv /uny/pkg/gcc/"$pkgver"/libexec/gcc/"$(/uny/pkg/gcc/"$pkgver"/bin/gcc -dumpmachine)"/"$gcc_upstream"/liblto_plugin.so \
        /uny/pkg/binutils/*/lib/bfd-plugins/

    echo -n "/uny/pkg/gcc/$pkgver/include:/uny/pkg/gcc/$pkgver/include/c++/$gcc_upstream" >/uny/paths/include-cplus

    ####################################################
}
