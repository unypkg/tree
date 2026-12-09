#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="binutils"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "zlib" "zstd")

pkg_fetch() {
    local git_repo="https://sourceware.org/git/binutils-gdb.git"
    local refs_out=""
    for attempt in 1 2 3; do
        refs_out="$(git ls-remote --refs --sort="v:refname" "$git_repo" "refs/tags/binutils-[0-9_]*" 2>/dev/null || true)"
        [[ -n "$refs_out" ]] && break
        sleep $((attempt * 2))
    done
    if [[ -z "$refs_out" ]]; then
        git_repo="https://github.com/bminor/binutils-gdb.git"
        refs_out="$(git ls-remote --refs --sort="v:refname" "$git_repo" "refs/tags/binutils-[0-9_]*" 2>/dev/null || true)"
    fi
    if [[ -n "${LFS_BINUTILS_VER:-}" ]] && git ls-remote --exit-code --heads "$git_repo" "refs/heads/binutils-${LFS_BINUTILS_VER//./_}-branch" >/dev/null 2>&1; then
        pkggit="${git_repo} refs/heads/binutils-${LFS_BINUTILS_VER//./_}-branch"
    else
        local branch_ver
        branch_ver="$(printf '%s\n' "$refs_out" | tail -n 1 | grep -Eo "[0-9_]*" | tail -n 1 | grep -Eo "[0-9]_[0-9]*")"
        pkggit="${git_repo} refs/heads/binutils-${branch_ver}-branch"
    fi
    gitdepth="--depth=25"
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --heads --sort="v:refname" $pkggit | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | grep -o "[0-9_]*" | tail -n 1 | sed "s|_|.|")"
    latest_commit_id=""
    rm -f "${pkgname}"-*.tar.* "vdet-${pkgname}" "release-${pkgname}"
    git_clone_source_repo
    latest_commit_id="$(git -C "$pkg_git_repo_dir" log --perl-regexp --author='^((?!GDB Administrator).*)$' -n 1 | grep "commit" | cut -d" " -f 2)"
    git -C "$pkg_git_repo_dir" checkout "$latest_commit_id"
    rm -rf "$pkg_git_repo_dir"/{contrib,djunpack.bat,gdb,gdb*,libbacktrace,libdecnumber,multilib.am,readline,sim}
    version_details
    archiving_source
    rm -rf "${pkgname}-${latest_ver}"
}

pkg_build() {
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        expect -c "spawn ls" || exit 1
    fi

    mkdir -v build
    cd build || exit

    ../configure --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --sysconfdir=/etc \
        --enable-gold \
        --enable-ld=default \
        --enable-plugins \
        --enable-shared \
        --disable-werror \
        --enable-64-bit-bfd \
        --with-system-zlib

    make tooldir=/uny/pkg/"$pkgname"/"$pkgver" -j"$(nproc)"
    if [[ "${UNY_RUN_TESTS:-no}" != "no" ]]; then
        LD_LIBRARY_PATH="$build_deps/lib" make -k -j"$(nproc)" check
    fi
    make tooldir=/uny/pkg/"$pkgname"/"$pkgver" install

    rm -fv /uny/pkg/"$pkgname"/"$pkgver"/lib/lib{bfd,ctf,ctf-nobfd,sframe,opcodes}.a
    rm -fv /uny/pkg/"$pkgname"/"$pkgver"/share/man/man1/{gprofng,gp-*}.1

    ####################################################
}
