#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="gcc"

uny_bdeps=("glibc" "linux-api-headers" "zlib" "zstd" "gmp" "mpfr" "mpc" "binutils")

uny_rdeps=("glibc:dev")

uny_lib_splits="
lib-gcc:    lib/libgcc_s.so*
lib-stdcxx: lib/libstdc++.so*
lib-gomp:   lib/libgomp.so*
lib-atomic: lib/libatomic.so*
"

pkg_build() {
    case $(uname -m) in
        x86_64)
            sed -e '/m64=/s/lib64/lib/' \
                -i.orig gcc/config/i386/t-linux64
            ;;
    esac

    # Change dynamic linker definition in source code
    local glibc_dir
    glibc_dir="$(uny_latest_pkg_dir glibc)/lib"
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
        --disable-nls \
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
    local binutils_bfd_plugins
    binutils_bfd_plugins="$(uny_latest_pkg_dir binutils)/lib/bfd-plugins"
    mkdir -pv "$binutils_bfd_plugins"
    ln -sfv /uny/pkg/gcc/"$pkgver"/libexec/gcc/"$(/uny/pkg/gcc/"$pkgver"/bin/gcc -dumpmachine)"/"$gcc_upstream"/liblto_plugin.so \
        "$binutils_bfd_plugins"/

    echo -n "/uny/pkg/gcc/$pkgver/include:/uny/pkg/gcc/$pkgver/include/c++/$gcc_upstream" >/uny/paths/include-cplus

    ####################################################
}
