#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2154,SC2086

# Build, source-fetch, dependency-staging, ELF-finalization, and fruit-splitting library.
# Sourced by tend/grow-fruit.sh and unypkg/root build scripts.

if ! declare -F uny_latest_pkg_dir >/dev/null 2>&1; then
    if [[ -f /uny/git/unypkg/lib/core.sh ]]; then
        source /uny/git/unypkg/lib/core.sh
    elif [[ -f /uny/pkg/unypkg/lib/core.sh ]]; then
        source /uny/pkg/unypkg/lib/core.sh
    fi
fi

shopt -s extglob nullglob

saved_shell_opts="$-"
if [[ $saved_shell_opts == *"x"* ]]; then
    x=yes
fi
if [[ $saved_shell_opts == *"v"* ]]; then
    v=yes
fi
set +vx

#############################################################################################################################
### Build Date, GitHub & Toolchain Helpers

function uny_build_date {
    uny_build_date_seconds_now="$(date +%s)"
    uny_build_date_now="$(date -d @"$uny_build_date_seconds_now" +"%Y-%m-%dT%H.%M.%SZ")"
    uny_snapshot_ver="$(date -u -d @"$uny_build_date_seconds_now" +"%Y.%m")-b${GITHUB_RUN_NUMBER:-${GITHUB_RUN_ID:-0}}"
    export uny_snapshot_ver
}

function uny_auto_github_conf {
    git config --global user.name "uny-auto"
    git config --global user.email "uny-auto@unyqly.com"
    git config --global advice.detachedHead false
}

function uny_ensure_test_repo {
    local repo="$1"
    if ! gh repo view "$repo" >/dev/null 2>&1; then
        gh repo create "$repo" --public --description "Isolated sandbox releases for unypkg test pipeline"
    fi
    if ! gh api "repos/${repo}/commits?per_page=1" >/dev/null 2>&1; then
        local b64_readme
        b64_readme="$(printf '# %s\n\nIsolated sandbox releases for unypkg test pipeline.\n' "$repo" | base64 -w0)"
        gh api -X PUT "repos/${repo}/contents/README.md" \
            -f message="init: initialize sandbox release repository" \
            -f content="$b64_readme" >/dev/null
    fi
}

# Resolve tested glibc, binutils, and gcc versions from LFS packages.ent
# Usage: uny_resolve_lfs_toolchain [stable-lfs|trunk-lfs|pinned]
function uny_resolve_lfs_toolchain {
    local mode="${1:-${UNY_TOOLCHAIN_SOURCE:-stable-lfs}}"
    if [[ "$mode" == "pinned" ]]; then
        export LFS_REF="pinned"
        export LFS_GLIBC_VER=""
        export LFS_BINUTILS_VER=""
        export LFS_GCC_VER=""
        return 0
    fi

    local lfs_repo="https://git.linuxfromscratch.org/lfs.git"
    local lfs_ref="trunk"
    if [[ "$mode" == "stable-lfs" ]]; then
        lfs_ref="$(git ls-remote --heads "$lfs_repo" | awk '{print $2}' | sed 's|^refs/heads/||' | grep -E '^[0-9]+\.[0-9]+$' | sort -V | tail -n 1)"
        [[ -z "$lfs_ref" ]] && lfs_ref="trunk"
    fi

    local tmp_lfs
    tmp_lfs="$(mktemp -d)"
    git clone --depth=1 --filter=blob:none --no-checkout -b "$lfs_ref" "$lfs_repo" "$tmp_lfs" >/dev/null 2>&1 || {
        rm -rf "$tmp_lfs"
        return 1
    }
    local entities
    entities="$(git -C "$tmp_lfs" show HEAD:packages.ent 2>/dev/null || true)"
    rm -rf "$tmp_lfs"

    LFS_REF="$lfs_ref"
    LFS_GLIBC_VER="$(printf '%s\n' "$entities" | sed -n 's/.*<!ENTITY glibc-version "\([^"]*\)">.*/\1/p' | head -n 1)"
    LFS_BINUTILS_VER="$(printf '%s\n' "$entities" | sed -n 's/.*<!ENTITY binutils-version "\([^"]*\)">.*/\1/p' | head -n 1)"
    LFS_GCC_VER="$(printf '%s\n' "$entities" | sed -n 's/.*<!ENTITY gcc-version "\([^"]*\)">.*/\1/p' | head -n 1)"
    export LFS_REF LFS_GLIBC_VER LFS_BINUTILS_VER LFS_GCC_VER

    echo "Resolved LFS ($LFS_REF): glibc=$LFS_GLIBC_VER binutils=$LFS_BINUTILS_VER gcc=$LFS_GCC_VER"
}

#############################################################################################################################
### Source Collection & Archiving Functions

function check_for_repo_and_create {
    if [[ "${UNY_TEST_MODE:-no}" == "yes" || "${UNY_CREATE_REPOS:-no}" != "yes" ]]; then
        return 0
    fi
    if [[ $(wget -q --server-response https://github.com/unypkg/"$pkgname" 2>&1 | grep HTTP | sed -e "s|[[:space:]]*HTTP/[0-9.]*[[:space:]]||" -e "s|[[:space:]]OK||") != 200 ]]; then
        [[ ! -d unygit ]] && mkdir -v unygit && git -C unygit clone https://github.com/unypkg/pkg-repo-template.git
        gh repo create unypkg/"$pkgname" --public
        git -C unygit clone https://"$GH_TOKEN"@github.com/unypkg/"$pkgname".git
        rm -rv unygit/pkg-repo-template/.git
        cp -aTv unygit/pkg-repo-template/ unygit/"$pkgname"/
        mv -v unygit/"$pkgname"/unypkg-pkg-build.sh unygit/"$pkgname"/unypkg-"$pkgname"-build.sh
        sed "s|unypkgx|$pkgname|g" -i unygit/"$pkgname"/unypkg-"$pkgname"-build.sh
        git -C unygit/"$pkgname" add .
        git -C unygit/"$pkgname" commit -m "Created unypkg repo with template unypkg/pkg-repo-template"
        git -C unygit/"$pkgname" push origin
    fi
}

function git_clone_source_repo {
    # shellcheck disable=SC2001
    pkg_head="$(echo "$latest_head" | sed "s|.*refs/[^/]*/||")"
    pkg_git_repo="$(echo "$pkggit" | cut --fields=1 --delimiter=" ")"
    pkg_git_repo_dir="$(basename "$pkg_git_repo" | cut -d. -f1)"
    [[ -d "$pkg_git_repo_dir" ]] && rm -rf "$pkg_git_repo_dir"
    # shellcheck disable=SC2086
    git clone $gitdepth --recurse-submodules -j8 --single-branch -b "$pkg_head" "$pkg_git_repo"
}

function uny_fetch_git {
    gitdepth="${gitdepth---depth=1}"
    tag_filter="${tag_filter:-v[0-9.]+$}"
    # shellcheck disable=SC2086
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" $pkggit | grep -E "$tag_filter" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | sed -e 's|.*/||' -e 's|^v||' -e "s|^${pkgname}-||")"
    latest_commit_id="$(echo "$latest_head" | cut -f1)"
    export latest_commit_id
    version_details
    git_clone_source_repo
    if declare -F pkg_prepare_source >/dev/null 2>&1; then
        pkg_prepare_source
    fi
    archiving_source
}

function check_if_newer_version {
    return 0
}

function uny_git_commit_count {
    local repo_url="${1:-}"
    local ref_name="${2:-}"
    local tmp_dir
    tmp_dir="$(mktemp -d)"
    local branch_arg=()
    if [[ -n "$ref_name" ]]; then
        ref_name="${ref_name#refs/heads/}"
        ref_name="${ref_name#refs/tags/}"
        branch_arg=(-b "$ref_name")
    fi
    if git clone --filter=blob:none --no-checkout --single-branch "${branch_arg[@]}" "$repo_url" "$tmp_dir" >/dev/null 2>&1; then
        git -C "$tmp_dir" rev-list --count HEAD 2>/dev/null || echo "0"
    else
        echo "0"
    fi
    rm -rf "$tmp_dir"
}

function version_details {
    latest_ver="${latest_ver//-/.}"
    {
        echo "$latest_ver"
        echo "$latest_commit_id"
        echo "$uny_build_date_now"
        echo "$uny_build_date_seconds_now"
    } >vdet-"$pkgname"
    check_if_newer_version
}

function archiving_source {
    [[ -z "${pkg_git_repo_dir:-}" ]] && pkg_git_repo_dir="$pkgname"
    if [[ -d "${pkg_git_repo_dir}/.git" ]]; then
        UNY_SOURCE_DATE_EPOCH="$(git -C "$pkg_git_repo_dir" log -1 --format=%ct 2>/dev/null || true)"
        export UNY_SOURCE_DATE_EPOCH
    fi
    [[ -z "${keep_git_dir:-}" ]] && rm -rf "$pkg_git_repo_dir"/.git "$pkg_git_repo_dir"/.git*
    [[ -d "$pkgname-$latest_ver" ]] && rm -rf "$pkgname-$latest_ver"
    mv -v "$pkg_git_repo_dir" "$pkgname-$latest_ver"
    # Dereference symlinks pointing into /uny/pkg/ so pollen tarballs never bake in version-pinned paths.
    local sym target tmp_sym
    while IFS= read -r -d '' sym; do
        target="$(readlink "$sym" 2>/dev/null || true)"
        if [[ "$target" == /uny/pkg/* && -e "$sym" ]]; then
            tmp_sym="$(mktemp "${sym}.uny.XXXXXX")"
            if cp -L --preserve=mode "$sym" "$tmp_sym" 2>/dev/null; then
                mv -f "$tmp_sym" "$sym"
            else
                rm -f "$tmp_sym"
            fi
        fi
    done < <(find "$pkgname-$latest_ver" -type l -print0)
    if [[ "${UNY_ARCHIVE_FORMAT:-xz}" == "zst" ]]; then
        tar --zstd -cf "$pkgname-$latest_ver".tar.zst "$pkgname-$latest_ver"
    else
        XZ_OPT="--threads=0" tar -cJpf "$pkgname-$latest_ver".tar.xz "$pkgname-$latest_ver"
    fi
    pkg_git_repo_dir=""
}

function repo_clone_version_archive {
    check_for_repo_and_create
    git_clone_source_repo
    version_details
    archiving_source
}

#############################################################################################################################
### Seedling Chroot Build Functions

function unpack_cd {
    cd "$UNY"/sources/ || exit 1
    local dir_match
    dir_match="$(find . -maxdepth 1 -mindepth 1 -type d -name "${pkgname}-*" | sed 's|^\./||' | sort -u | head -n 1)"
    if [[ -z "$dir_match" ]]; then
        local -a archives=("${pkgname}"-*.tar.*)
        if [[ ${#archives[@]} -eq 0 ]]; then
            echo "ERROR: Missing source archive for $pkgname in $UNY/sources" >&2
            exit 1
        fi
        tar --auto-compress -xf "${archives[0]}" || exit 1
        dir_match="$(find . -maxdepth 1 -mindepth 1 -type d -name "${pkgname}-*" | sed 's|^\./||' | sort -u | head -n 1)"
    fi
    cd "$dir_match" || exit 1
}

function cleanup {
    cd "$UNY"/sources/ || exit 1
    find . -maxdepth 1 -mindepth 1 -type d -name "${pkgname}-*" -exec rm -rf {} +
}

#############################################################################################################################
### Build Isolation, Deterministic Linking & Finalization

function uny_link_dir_entries {
    local src_dir="$1"
    local dst_dir="$2"
    [[ -d "$src_dir" ]] || return 0
    mkdir -p "$dst_dir"
    local item base
    for item in "$src_dir"/*; do
        [[ -e "$item" || -L "$item" ]] || continue
        base="$(basename "$item")"
        if [[ -d "$item" && -d "$dst_dir/$base" ]]; then
            if [[ -L "$dst_dir/$base" ]]; then
                local prev_target
                prev_target="$(readlink "$dst_dir/$base")"
                rm -f "$dst_dir/$base"
                uny_link_dir_entries "$prev_target" "$dst_dir/$base"
            fi
            uny_link_dir_entries "$item" "$dst_dir/$base"
        else
            ln -sfn "$item" "$dst_dir/$base"
        fi
    done
}

# Stage only declared build dependencies into /uny/build/<pkgname>/deps
# Usage: uny_stage_build_deps <pkgname> [dep1 dep2 ...]
function uny_stage_build_deps {
    local had_x=0 had_v=0
    [[ $- == *x* ]] && had_x=1
    [[ $- == *v* ]] && had_v=1
    set +vx

    local name="${1:-$pkgname}"
    shift || true

    local -a deps=("$@")
    if [[ ${#deps[@]} -eq 0 ]]; then
        [[ -d /uny/pkg/linux-api-headers ]] && deps+=("linux-api-headers")
        [[ -d /uny/pkg/glibc ]] && deps+=("glibc")
        [[ -d /uny/pkg/gcc ]] && deps+=("gcc")
    elif [[ "${deps[0]}" == "@all" ]]; then
        deps=()
        local p
        for p in /uny/pkg/*; do
            [[ -d "$p" ]] || continue
            [[ "$(basename "$p")" == "$name" ]] && continue
            deps+=("$(basename "$p")")
        done
    fi

    local build_root="/uny/build/$name"
    local build_deps="$build_root/deps"
    rm -rf "$build_root"
    mkdir -p "$build_deps/include" "$build_deps/lib" "$build_deps/lib/pkgconfig" "$build_deps/lib/cmake" "$build_deps/share/pkgconfig" "$build_deps/share/aclocal"

    local -A direct_deps=()
    local dep
    for dep in "${deps[@]}"; do
        direct_deps["$dep"]=1
    done

    local -a bin_dirs=()
    local -a staged_bdeps=()
    local -a stage_queue=("${deps[@]}")
    local base_dep
    for base_dep in linux-api-headers glibc gcc; do
        if [[ "$name" != "$base_dep" && -d "/uny/pkg/$base_dep" ]]; then
            stage_queue+=("$base_dep")
        fi
    done
    local -A seen_deps=()
    local dep_dir rdep_file rdep_line rdep_name
    while [[ ${#stage_queue[@]} -gt 0 ]]; do
        dep="${stage_queue[0]}"
        stage_queue=("${stage_queue[@]:1}")
        local dep_pkg="$dep" dep_slot=""
        if [[ "$dep" == */* ]]; then
            dep_pkg="${dep%%/*}"
            dep_slot="${dep#*/}"
        fi
        [[ -n "$dep_pkg" && -z "${seen_deps[$dep_pkg]:-}" ]] || continue
        seen_deps["$dep_pkg"]=1

        if [[ -n "$dep_slot" ]]; then
            dep_dir="$(find "/uny/pkg/${dep_pkg}" -mindepth 1 -maxdepth 1 -type d -name "${dep_slot}*" 2>/dev/null | sort -V | tail -n 1 || true)"
        else
            dep_dir="$(uny_latest_pkg_dir "$dep_pkg" 2>/dev/null || true)"
        fi
        [[ -n "$dep_dir" && -d "$dep_dir" ]] || continue
        if [[ -n "${direct_deps[$dep]:-}" ]]; then
            staged_bdeps+=("unypkg/${dep_pkg}/$(basename "$dep_dir")")
            if [[ -d "$dep_dir/bin" ]]; then
                bin_dirs+=("$dep_dir/bin")
            fi
        fi

        uny_link_dir_entries "$dep_dir/include" "$build_deps/include"
        for libdir_name in lib lib64; do
            if [[ -d "$dep_dir/$libdir_name" ]]; then
                for item in "$dep_dir/$libdir_name"/*; do
                    [[ -e "$item" || -L "$item" ]] || continue
                    local b
                    b="$(basename "$item")"
                    [[ "$b" == "pkgconfig" || "$b" == "cmake" ]] && continue
                    ln -sfn "$item" "$build_deps/lib/$b"
                done
            fi
        done
        uny_link_dir_entries "$dep_dir/lib/pkgconfig" "$build_deps/lib/pkgconfig"
        uny_link_dir_entries "$dep_dir/lib/cmake" "$build_deps/lib/cmake"
        uny_link_dir_entries "$dep_dir/share/pkgconfig" "$build_deps/share/pkgconfig"
        uny_link_dir_entries "$dep_dir/share/aclocal" "$build_deps/share/aclocal"

        rdep_file=""
        if [[ -s "$dep_dir/meta/rdep" ]]; then
            rdep_file="$dep_dir/meta/rdep"
        elif [[ -s "$dep_dir/.uny/rdep" ]]; then
            rdep_file="$dep_dir/.uny/rdep"
        fi
        if [[ -n "$rdep_file" ]]; then
            while IFS= read -r rdep_line || [[ -n "$rdep_line" ]]; do
                rdep_line="${rdep_line#unypkg/}"
                rdep_name="${rdep_line%%/*}"
                if [[ -n "$rdep_name" && "$rdep_name" != "$name" && -z "${seen_deps[$rdep_name]:-}" ]]; then
                    stage_queue+=("$rdep_name")
                fi
            done <"$rdep_file"
        fi
    done

    : >"$build_root/bdep.tmp"
    if [[ ${#staged_bdeps[@]} -gt 0 ]]; then
        printf '%s\n' "${staged_bdeps[@]}" | sort -u >"$build_root/bdep.tmp"
    fi

    # Drop staged .la symlinks so libtool never chases stale absolute .la dependency paths.
    find "$build_deps/lib" -maxdepth 1 -type l -name '*.la' -delete

    unset CPATH
    export build_deps
    export C_INCLUDE_PATH="$build_deps/include"
    local cxx_inc_dir=""
    local cxx_arch_dir=""
    local d sub gcc_latest_dir=""
    gcc_latest_dir="$(uny_latest_pkg_dir gcc 2>/dev/null || true)"
    for d in "$build_deps/include/c++"/* ${gcc_latest_dir:+"$gcc_latest_dir"/include/c++/*}; do
        if [[ -d "$d" ]]; then
            cxx_inc_dir="$d"
            for sub in "$cxx_inc_dir"/*-linux-gnu*; do
                if [[ -d "$sub" ]]; then
                    cxx_arch_dir="$sub"
                    break
                fi
            done
            break
        fi
    done
    if [[ -n "$cxx_inc_dir" ]]; then
        if [[ -n "$cxx_arch_dir" ]]; then
            export CPLUS_INCLUDE_PATH="${cxx_inc_dir}:${cxx_arch_dir}:${build_deps}/include"
        else
            export CPLUS_INCLUDE_PATH="${cxx_inc_dir}:${build_deps}/include"
        fi
    else
        export CPLUS_INCLUDE_PATH="$build_deps/include"
    fi
    export LIBRARY_PATH="$build_deps/lib"
    export CMAKE_PREFIX_PATH="$build_deps"
    export PKG_CONFIG_PATH="$build_deps/share/pkgconfig:$build_deps/lib/pkgconfig"
    export PKG_CONFIG_LIBDIR="$PKG_CONFIG_PATH"
    local tool_dep tool_dir
    for tool_dep in pkgconf libtool gettext; do
        tool_dir="$(uny_latest_pkg_dir "$tool_dep" 2>/dev/null || true)"
        if [[ -n "$tool_dir" && -d "$tool_dir/share/aclocal" ]]; then
            uny_link_dir_entries "$tool_dir/share/aclocal" "$build_deps/share/aclocal"
        fi
    done
    export ACLOCAL_PATH="$build_deps/share/aclocal"
    export CFLAGS="-O2"
    export CXXFLAGS="$CFLAGS"

    export LD_LIBRARY_PATH="$build_deps/lib"
    # shellcheck disable=SC2016
    local origin_rpath='$ORIGIN/../dep:$ORIGIN/../lib:$ORIGIN:/uny/nux/glibc'

    local glibc_ld
    local ld_name
    ld_name="$(uny_glibc_loader_name 2>/dev/null || true)"
    if [[ -n "$ld_name" && -e "/uny/nux/glibc/${ld_name}" ]]; then
        glibc_ld="/uny/nux/glibc/${ld_name}"
    else
        glibc_ld="$(uny_glibc_ld 2>/dev/null || true)"
    fi
    # Derive $LIBRARY_PATH/specs from `gcc -dumpspecs` so built-in specs stay intact
    # while injecting $ORIGIN RPATH without Make/shell mangling.
    if command -v gcc >/dev/null 2>&1; then
        local extra_link=""
        if [[ -n "$glibc_ld" ]]; then
            extra_link=" %{!r:%{!static:%{!static-pie:--disable-new-dtags -rpath ${origin_rpath}}}} %{!r:%{!static:%{!static-pie:%{!shared:%{!nostdlib:-dynamic-linker ${glibc_ld}}}}}}"
        else
            extra_link=" %{!r:%{!static:%{!static-pie:--disable-new-dtags -rpath ${origin_rpath}}}}"
        fi
        gcc -dumpspecs | awk -v extra="$extra_link" '
            { print }
            $0 == "*link:" {
                if (getline nextline > 0) {
                    print nextline extra
                }
            }
        ' >"$build_deps/lib/specs"
    fi
    if [[ -n "$glibc_ld" ]]; then
        export ldflags="-Wl,--dynamic-linker=${glibc_ld}"
    else
        export ldflags=""
    fi
    export LDFLAGS="$ldflags"

    local new_path=""
    local bdir
    for bdir in "${bin_dirs[@]}"; do
        new_path="${new_path:+$new_path:}$bdir"
    done
    if [[ -L /uny/nux && -d /uny/nux/bin ]]; then
        new_path="${new_path:+$new_path:}/uny/nux/bin"
    elif [[ -f /uny/paths/bin ]]; then
        new_path="${new_path:+$new_path:}$(cat /uny/paths/bin)"
    fi
    export PATH="${new_path:+$new_path:}/usr/bin:/bin:/usr/sbin:/sbin"
    echo "Staged build deps for $name: ${staged_bdeps[*]:-none}"
    [[ $had_v -eq 1 ]] && set -v
    [[ $had_x -eq 1 ]] && set -x
}

# Enforce $ORIGIN-only RPATH/RUNPATH on ELF files under <pkgdir>.
# Strips /uny/pkg/*, /uny/build/*, /uny/sources/*, /usr/*, /lib*, and any
# other non-$ORIGIN entries using patchelf.
function uny_sanitize_rpath {
    local pkgdir="$1"
    [[ -d "$pkgdir" ]] || return 1

    if ! command -v readelf >/dev/null 2>&1; then
        echo "WARNING: readelf not found; skipping RPATH sanitization." >&2
        return 0
    fi
    if ! command -v patchelf >/dev/null 2>&1; then
        return 0
    fi

    local f rel_f elf_dir raw clean_rpath rc dev_ino
    local -A seen_inodes=()
    while IFS= read -r -d '' f; do
        dev_ino="$(stat -c '%d:%i' "$f" 2>/dev/null || true)"
        if [[ -n "$dev_ino" ]]; then
            [[ -n "${seen_inodes[$dev_ino]:-}" ]] && continue
            seen_inodes["$dev_ino"]=1
        fi
        uny_is_elf "$f" || continue

        raw="$(readelf -d "$f" 2>/dev/null | awk '
            /\((RPATH|RUNPATH)\)/ {
                s = $0
                if (match(s, /\[[^]]*\]/)) {
                    val = substr(s, RSTART + 1, RLENGTH - 2)
                    if (out != "") out = out ":"
                    out = out val
                }
            }
            END { print out }
        ')"
        [[ -n "$raw" ]] || continue

        rel_f="${f#"$pkgdir/"}"
        elf_dir="$(dirname "$rel_f")"
        clean_rpath="$(printf '%s\n' "$raw" | awk -F: -v pkgdir="$pkgdir" -v elf_dir="$elf_dir" '
            function rel_to_origin(target_rel,   ne, nt, ea, ta, i, common, up, res) {
                if (elf_dir == "." || elf_dir == "") {
                    return "$ORIGIN/" target_rel
                }
                ne = split(elf_dir, ea, "/")
                nt = split(target_rel, ta, "/")
                common = 0
                while (common < ne && common < nt && ea[common + 1] == ta[common + 1]) {
                    common++
                }
                res = "$ORIGIN"
                for (i = common + 1; i <= ne; i++) {
                    res = res "/.."
                }
                for (i = common + 1; i <= nt; i++) {
                    res = res "/" ta[i]
                }
                return res
            }
            {
                for (i = 1; i <= NF; i++) {
                    e = $i
                    if (e == "") continue
                    if (index(e, pkgdir "/") == 1) {
                        e = rel_to_origin(substr(e, length(pkgdir) + 2))
                    } else if (e == pkgdir) {
                        e = rel_to_origin("")
                    } else if (e ~ /\/uny\/pkg\// || e ~ /\/uny\/build\// || e ~ /\/uny\/sources\//) {
                        continue
                    }
                    if (e ~ /^\$ORIGIN($|\/)/ || e == "/uny/nux/glibc") {
                        if (!seen[e]++) {
                            out = (out == "" ? e : out ":" e)
                        }
                    }
                }
            }
            END { print out }
        ')"

        if [[ "$clean_rpath" != "$raw" ]]; then
            rel_f="${f#"$pkgdir/"}"
            rc=0
            if [[ -n "$clean_rpath" ]]; then
                patchelf --set-rpath "$clean_rpath" "$f" || rc=$?
                echo "Sanitized RPATH in ${rel_f}: ${raw} -> ${clean_rpath}"
            else
                patchelf --remove-rpath "$f" || rc=$?
                echo "Sanitized RPATH in ${rel_f}: ${raw} -> (removed)"
            fi
            if [[ "$rc" -ne 0 ]]; then
                echo "ERROR: patchelf failed on $f" >&2
                return 1
            fi
        fi
    done < <(find "$pkgdir" -path "$pkgdir/dep" -prune -o -path "$pkgdir/meta" -prune -o -type f -print0)
    return 0
}

# Verify every ELF under <pkgdir> has strictly $ORIGIN-relative RPATH/RUNPATH.
function uny_verify_rpath {
    local pkgdir="$1"
    [[ -d "$pkgdir" ]] || return 1

    if ! command -v readelf >/dev/null 2>&1; then
        echo "ERROR: readelf not found; cannot verify RPATH/RUNPATH." >&2
        return 1
    fi

    local f bad_count=0 line_errs
    while IFS= read -r -d '' f; do
        uny_is_elf "$f" || continue

        line_errs="$(readelf -d "$f" 2>/dev/null | awk -v file="$f" '
            /\((RPATH|RUNPATH)\)/ {
                raw = $0
                if (match(raw, /\[[^]]*\]/)) {
                    val = substr(raw, RSTART + 1, RLENGTH - 2)
                    n = split(val, parts, ":")
                    for (i = 1; i <= n; i++) {
                        e = parts[i]
                        if (e == "") continue
                        if (e ~ /\/uny\/pkg\// || e ~ /\/uny\/build\// || e ~ /\/uny\/sources\// || (e !~ /^\$ORIGIN($|\/)/ && e != "/uny/nux/glibc")) {
                            print "ERROR: Invalid RPATH/RUNPATH in " file ": " e " (full: " val ")"
                        }
                    }
                }
            }
        ')"
        if [[ -n "$line_errs" ]]; then
            printf '%s\n' "$line_errs" >&2
            bad_count=$((bad_count + 1))
        fi
    done < <(find "$pkgdir" -path "$pkgdir/dep" -prune -o -path "$pkgdir/meta" -prune -o -type f -print0)

    if [[ "$bad_count" -gt 0 ]]; then
        echo "ERROR: RPATH/RUNPATH hygiene check failed on ${bad_count} ELF file(s) under ${pkgdir}." >&2
        return 1
    fi
    return 0
}

# Rewrite any host dynamic linker PT_INTERP (/lib64/ld-linux-* or /lib/ld-linux-*)
# to the active /uny/pkg/glibc/*/lib/ld-linux-*.
# Mirrors uny_sanitize_rpath + uny_verify_rpath for binaries built outside GCC specs
# (e.g. Rust/cargo, Go, direct ld, or build systems overriding LDFLAGS).
function uny_sanitize_interp {
    local pkgdir="$1"
    [[ -d "$pkgdir" ]] || return 1

    if ! command -v patchelf >/dev/null 2>&1; then
        echo "ERROR: patchelf not found; cannot sanitize PT_INTERP." >&2
        return 1
    fi
    if ! command -v readelf >/dev/null 2>&1; then
        echo "ERROR: readelf not found; cannot sanitize PT_INTERP." >&2
        return 1
    fi

    local ld_name uny_ld glibc_dir
    ld_name="$(uny_glibc_loader_name)" || return 1
    if [[ -e "/uny/nux/glibc/${ld_name}" ]]; then
        uny_ld="/uny/nux/glibc/${ld_name}"
    else
        glibc_dir="$(find /uny/pkg/glibc -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -n 1 || true)"
        uny_ld=""
        if [[ -n "$glibc_dir" && -e "$glibc_dir/lib/${ld_name}" ]]; then
            uny_ld="$glibc_dir/lib/${ld_name}"
        fi
    fi
    if [[ -z "$uny_ld" || ! -e "$uny_ld" ]]; then
        echo "ERROR: Active /uny/nux/glibc/${ld_name} not found; cannot sanitize PT_INTERP." >&2
        return 1
    fi

    local f interp dev_ino
    local -A seen_inodes=()
    while IFS= read -r -d '' f; do
        dev_ino="$(stat -c '%d:%i' "$f" 2>/dev/null || true)"
        if [[ -n "$dev_ino" ]]; then
            [[ -n "${seen_inodes[$dev_ino]:-}" ]] && continue
            seen_inodes["$dev_ino"]=1
        fi
        uny_is_elf "$f" || continue

        interp="$(readelf -lW "$f" 2>/dev/null | awk '
            /Requesting program interpreter:/ {
                sub(/.*Requesting program interpreter:[[:space:]]*/, "")
                sub(/\].*/, "")
                print
                exit
            }
        ' || true)"
        [[ -n "$interp" ]] || continue

        if [[ "$interp" == /lib64/ld-linux-* || "$interp" == /lib/ld-linux-* || ("$uny_ld" == /uny/nux/glibc/* && ("$interp" == /uny/pkg/glibc/*/lib/ld-linux-* || "$interp" == /nux/glibc/ld-linux-*)) ]]; then
            patchelf --set-interpreter "$uny_ld" "$f" || {
                echo "ERROR: patchelf --set-interpreter failed on ${f}" >&2
                return 1
            }
        fi
    done < <(find "$pkgdir" -path "$pkgdir/dep" -prune -o -path "$pkgdir/meta" -prune -o -path "*/testdata" -prune -o -type f -print0)

    return 0
}

# Verify every ELF under <pkgdir> with a PT_INTERP header uses a /uny/pkg/glibc/* dynamic linker.
function uny_verify_interp {
    local pkgdir="$1"
    [[ -d "$pkgdir" ]] || return 1

    if ! command -v readelf >/dev/null 2>&1; then
        echo "ERROR: readelf not found; cannot verify PT_INTERP." >&2
        return 1
    fi

    local f interp bad_count=0
    while IFS= read -r -d '' f; do
        uny_is_elf "$f" || continue

        interp="$(readelf -lW "$f" 2>/dev/null | awk '
            /Requesting program interpreter:/ {
                sub(/.*Requesting program interpreter:[[:space:]]*/, "")
                sub(/\].*/, "")
                print
                exit
            }
        ' || true)"
        [[ -n "$interp" ]] || continue

        if [[ "$interp" != /uny/nux/glibc/ld-linux-* && "$interp" != /uny/pkg/glibc/*/lib/ld-linux-* ]]; then
            echo "ERROR: Non-/uny PT_INTERP in ${f}: ${interp}" >&2
            bad_count=$((bad_count + 1))
        elif [[ ! -e "$interp" ]]; then
            echo "ERROR: Missing PT_INTERP target in ${f}: ${interp}" >&2
            bad_count=$((bad_count + 1))
        fi
    done < <(find "$pkgdir" -path "$pkgdir/dep" -prune -o -path "$pkgdir/meta" -prune -o -path "*/testdata" -prune -o -type f -print0)

    if [[ "$bad_count" -gt 0 ]]; then
        echo "ERROR: PT_INTERP check failed on ${bad_count} ELF file(s) under ${pkgdir}." >&2
        return 1
    fi
    return 0
}

# Arch-aware glibc dynamic linker filename (x86_64, aarch64).
function uny_glibc_loader_name {
    local arch="${1:-$(uname -m)}"
    case "$arch" in
        x86_64 | amd64) printf 'ld-linux-x86-64.so.2\n' ;;
        aarch64 | arm64) printf 'ld-linux-aarch64.so.1\n' ;;
        *)
            echo "ERROR: Unsupported architecture for glibc dynamic linker: ${arch}" >&2
            return 1
            ;;
    esac
}

# Match core glibc + kernel vDSO SONAMEs excluded from per-fruit dep/ and needs:.
function uny_is_glibc_soname {
    case "$1" in
        ld-linux-x86-64.so.2 | ld-linux-aarch64.so.1 | libc.so.6 | libm.so.6 | \
            libdl.so.2 | libpthread.so.0 | librt.so.1 | libresolv.so.2 | \
            libutil.so.1 | libanl.so.1 | libmvec.so.1 | libnss_*.so.* | \
            libBrokenLocale.so.1 | libnsl.so.1 | libthread_db.so.1 | libpcprofile.so | \
            linux-vdso.so.1)
            return 0
            ;;
        *) return 1 ;;
    esac
}

# Atomically strip an ELF file to avoid SIGBUS on self-mapped libraries
# (e.g. binutils strip modifying its own libsframe.so) while preserving hardlinks.
function uny_atomic_strip {
    local f="$1"
    local search_root="${2:-}"
    local tmp_f="${f}.strip.tmp"
    local nlink sib
    local -a siblings=()

    if ! strip --strip-unneeded -o "$tmp_f" "$f" 2>/dev/null; then
        rm -f "$tmp_f"
        return 0
    fi
    chmod --reference="$f" "$tmp_f" 2>/dev/null || true
    chown --reference="$f" "$tmp_f" 2>/dev/null || true

    nlink="$(stat -c '%h' "$f" 2>/dev/null || echo 1)"
    if [[ $nlink -gt 1 && -n $search_root && -d $search_root ]]; then
        while IFS= read -r -d '' sib; do
            siblings+=("$sib")
        done < <(find "$search_root" -xdev -samefile "$f" -print0 2>/dev/null)
        if [[ ${#siblings[@]} -gt 0 ]]; then
            for sib in "${siblings[@]}"; do
                ln -f "$tmp_f" "$sib"
            done
            rm -f "$tmp_f"
            return 0
        fi
    fi

    mv -f "$tmp_f" "$f"
}

# Rewrite cross-package interpreter shebangs (#!/uny/pkg/<dep>/<ver>/bin/<interp>)
# to #!/uny/nux/bin/<interp> so dep revision bumps and unyp gc never break installed tools.
function uny_sanitize_shebang {
    local f="$1"
    local self_pkg="${2:-}"
    local only_broken="${3:-0}"
    local magic first_line rest interp_pkg interp_path interp_name interp_args new_line tmp_f
    IFS= read -r -n 2 magic <"$f" 2>/dev/null || return 0
    [[ "$magic" == "#!" ]] || return 0
    IFS= read -r first_line <"$f" 2>/dev/null || return 0
    [[ "$first_line" =~ ^#![[:space:]]*/uny/pkg/([^/]+)/[^/]+/bin/(perl|python3?|bash|sh|g?awk|sed|ruby)([[:space:]].*)?$ ]] || return 0
    interp_pkg="${BASH_REMATCH[1]}"
    interp_name="${BASH_REMATCH[2]}"
    interp_args="${BASH_REMATCH[3]:-}"
    if [[ -n "$self_pkg" && "$interp_pkg" == "$self_pkg" ]]; then
        return 0
    fi
    rest="${first_line#\#!}"
    rest="${rest#"${rest%%[![:space:]]*}"}"
    interp_path="${rest%%[[:space:]]*}"
    if [[ "$only_broken" == "1" && -x "$interp_path" ]]; then
        return 0
    fi
    new_line="#!/uny/nux/bin/${interp_name}${interp_args}"
    [[ "$first_line" == "$new_line" ]] && return 0
    tmp_f="$(mktemp "$(dirname "$f")/.uny-shebang.XXXXXX")" || return 0
    if {
        printf '%s\n' "$new_line"
        tail -n +2 "$f"
    } >"$tmp_f" && chmod --reference="$f" "$tmp_f"; then
        mv -f "$tmp_f" "$f"
    else
        rm -f "$tmp_f"
    fi
}

# Finalize a built package in /uny/pkg/<pkgname>/<pkgver_rev>
function uny_finalize_pkg {
    local name="${1:-$pkgname}"
    local ver_rev="${2:-$pkgver}"
    local pkgdir="/uny/pkg/$name/$ver_rev"
    local build_deps="/uny/build/$name/deps"

    [[ -d "$pkgdir" ]] || return 1

    local had_x=0 had_v=0
    [[ $- == *x* ]] && had_x=1
    [[ $- == *v* ]] && had_v=1
    set +vx

    uny_consolidate_sbin "$pkgdir"
    if [[ -d "$pkgdir/lib64" && ! -L "$pkgdir/lib64" ]]; then
        mkdir -p "$pkgdir/lib"
        cp -a "$pkgdir/lib64"/. "$pkgdir/lib"/
        rm -rf "${pkgdir:?}/lib64"
    elif [[ -L "$pkgdir/lib64" ]]; then
        rm -f "$pkgdir/lib64"
    fi
    mkdir -p "$pkgdir/dep" "$pkgdir/meta"
    find "$pkgdir" -path "$pkgdir/dep" -prune -o -path "$pkgdir/meta" -prune -o -type f -name '*.la' -exec rm -f -- {} +

    local -A needed_sonames=()
    local -A provided_sonames=()
    local -A seen_inodes=()
    local f soname dev_ino

    while IFS= read -r -d '' f; do
        dev_ino="$(stat -c '%d:%i' "$f" 2>/dev/null || true)"
        if [[ -n "$dev_ino" ]]; then
            [[ -n "${seen_inodes[$dev_ino]:-}" ]] && continue
            seen_inodes["$dev_ino"]=1
        fi
        if ! uny_is_elf "$f"; then
            case "$f" in
                *.a | *.o | *.h | *.c | *.cc | *.cpp | *.so | *.so.*) ;;
                *) uny_sanitize_shebang "$f" "$name" ;;
            esac
            continue
        fi

        uny_atomic_strip "$f" "$pkgdir"

        if command -v readelf >/dev/null 2>&1; then
            while IFS= read -r soname; do
                [[ -n "$soname" ]] && needed_sonames["$soname"]=1
            done < <(readelf -d "$f" 2>/dev/null | sed -n 's/.*(NEEDED).*Shared library: \[\(.*\)\].*/\1/p')
            while IFS= read -r soname; do
                [[ -n "$soname" ]] && provided_sonames["$soname"]=1
            done < <(readelf -d "$f" 2>/dev/null | sed -n 's/.*(SONAME).*Library soname: \[\(.*\)\].*/\1/p')
        fi

        local rel_elf="${f#"$pkgdir/"}"
        local elf_dir
        elf_dir="$(dirname "$rel_elf")"
        if [[ "$elf_dir" == */* ]]; then
            local parent_dir="${elf_dir%/*}"
            if [[ ! -e "$pkgdir/$parent_dir/dep" && ! -L "$pkgdir/$parent_dir/dep" ]]; then
                local up_prefix="" segs="$parent_dir"
                while [[ -n "$segs" ]]; do
                    up_prefix="../${up_prefix}"
                    if [[ "$segs" == */* ]]; then
                        segs="${segs%/*}"
                    else
                        segs=""
                    fi
                done
                ln -sfn "${up_prefix}dep" "$pkgdir/$parent_dir/dep"
            fi
        fi
    done < <(find "$pkgdir" -path "$pkgdir/dep" -prune -o -path "$pkgdir/meta" -prune -o -type f -print0)

    local -A rdep_pkgs=()
    local -A seen_sonames=()
    local -A trans_dep_dirs=()
    local -a soname_queue=("${!needed_sonames[@]}")
    local resolved dep_pkg_ver trans_soname trans_dir
    while [[ ${#soname_queue[@]} -gt 0 ]]; do
        soname="${soname_queue[0]}"
        soname_queue=("${soname_queue[@]:1}")
        [[ -n "$soname" && -z "${seen_sonames[$soname]:-}" ]] || continue
        seen_sonames["$soname"]=1

        [[ "$soname" == ld-linux* ]] && continue
        if uny_is_glibc_soname "$soname"; then
            continue
        fi
        if [[ -e "$pkgdir/lib/$soname" || -L "$pkgdir/lib/$soname" ]]; then
            continue
        fi

        resolved=""
        if [[ -e "$build_deps/lib/$soname" || -L "$build_deps/lib/$soname" ]]; then
            resolved="$(readlink -f "$build_deps/lib/$soname" 2>/dev/null || true)"
        fi
        if [[ -z "$resolved" || ! -e "$resolved" ]]; then
            for trans_dir in "${!trans_dep_dirs[@]}"; do
                if [[ -e "$trans_dir/$soname" || -L "$trans_dir/$soname" ]]; then
                    resolved="$(readlink -f "$trans_dir/$soname" 2>/dev/null || true)"
                    [[ -n "$resolved" && -e "$resolved" ]] && break
                fi
            done
        fi
        if [[ -z "$resolved" || ! -e "$resolved" ]]; then
            local candidate
            for fallback_pkg in glibc gcc; do
                candidate="$(uny_latest_pkg_dir "$fallback_pkg" 2>/dev/null || true)"
                if [[ -n "$candidate" && -e "$candidate/lib/$soname" ]]; then
                    resolved="$(readlink -f "$candidate/lib/$soname" 2>/dev/null || true)"
                    break
                fi
            done
        fi

        if [[ -n "$resolved" && -e "$resolved" ]]; then
            if [[ "$resolved" == /pkg/* ]]; then
                resolved="/uny${resolved}"
            fi
            ln -sfn "$resolved" "$pkgdir/dep/$soname"
            if [[ "$resolved" == /uny/pkg/* ]]; then
                dep_pkg_ver="${resolved#/uny/pkg/}"
                dep_pkg_ver="$(printf '%s\n' "$dep_pkg_ver" | cut -d/ -f1,2)"
                if [[ "$dep_pkg_ver" != "$name/$ver_rev" ]]; then
                    rdep_pkgs["unypkg/$dep_pkg_ver"]=1
                fi
                if [[ -d "/uny/pkg/$dep_pkg_ver/dep" ]]; then
                    trans_dep_dirs["/uny/pkg/$dep_pkg_ver/dep"]=1
                fi
            fi
            if command -v readelf >/dev/null 2>&1; then
                while IFS= read -r trans_soname; do
                    if [[ -n "$trans_soname" && -z "${seen_sonames[$trans_soname]:-}" ]]; then
                        soname_queue+=("$trans_soname")
                    fi
                done < <(readelf -d "$resolved" 2>/dev/null | sed -n 's/.*(NEEDED).*Shared library: \[\(.*\)\].*/\1/p')
            fi
        fi
    done

    # Write sorted unique DT_SONAME exports (elf_provides) and external DT_NEEDED (elf_needs).
    if [[ ${#provided_sonames[@]} -gt 0 ]]; then
        printf '%s\n' "${!provided_sonames[@]}" | LC_ALL=C sort -u >"$pkgdir/meta/elf_provides"
    else
        rm -f "$pkgdir/meta/elf_provides"
    fi
    local -a ext_needs=()
    local ns
    for ns in "${!needed_sonames[@]}"; do
        [[ -n "${provided_sonames[$ns]:-}" ]] && continue
        uny_is_glibc_soname "$ns" && continue
        ext_needs+=("$ns")
    done
    if [[ ${#ext_needs[@]} -gt 0 ]]; then
        printf '%s\n' "${ext_needs[@]}" | LC_ALL=C sort -u >"$pkgdir/meta/elf_needs"
    else
        rm -f "$pkgdir/meta/elf_needs"
    fi

    if [[ -n "${manual_deps[*]:-}" ]]; then
        local mandep mandep_ver
        for mandep in "${manual_deps[@]}"; do
            mandep_ver="$(uny_latest_pkg_ver "$mandep" 2>/dev/null || true)"
            if [[ -n "$mandep_ver" ]]; then
                rdep_pkgs["unypkg/$mandep/$mandep_ver"]=1
            fi
        done
    fi
    if [[ -n "${uny_rdeps[*]:-}" ]]; then
        local rdep_decl rdep_pkg_part rdep_ver
        for rdep_decl in "${uny_rdeps[@]}"; do
            rdep_decl="${rdep_decl#unypkg/}"
            rdep_pkg_part="${rdep_decl%:*}"
            if [[ "$rdep_pkg_part" == */* ]]; then
                rdep_pkgs["unypkg/$rdep_pkg_part"]=1
            else
                rdep_ver="$(uny_latest_pkg_ver "$rdep_pkg_part" 2>/dev/null || true)"
                if [[ -n "$rdep_ver" ]]; then
                    rdep_pkgs["unypkg/$rdep_pkg_part/$rdep_ver"]=1
                fi
            fi
        done
    fi

    : >"$pkgdir/meta/rdep"
    if [[ ${#rdep_pkgs[@]} -gt 0 ]]; then
        printf '%s\n' "${!rdep_pkgs[@]}" | sort -u >"$pkgdir/meta/rdep"
    fi

    local hook_fn hook_file
    for hook_fn in pre_install post_install; do
        hook_file="$pkgdir/meta/${hook_fn//_/-}.sh"
        if declare -F "pkg_${hook_fn}" >/dev/null 2>&1; then
            {
                printf '#!/usr/bin/env bash\nset -euo pipefail\n'
                declare -f "pkg_${hook_fn}"
                printf 'pkg_%s\n' "$hook_fn"
            } >"$hook_file"
            chmod +x "$hook_file"
        fi
    done

    if [[ -f "/uny/build/$name/bdep.tmp" ]]; then
        cp -f "/uny/build/$name/bdep.tmp" "$pkgdir/meta/bdep"
    else
        : >"$pkgdir/meta/bdep"
    fi

    : >"$pkgdir/meta/tchain"
    local tc_pkg tc_ver
    for tc_pkg in glibc binutils gcc linux-api-headers pkgconf; do
        tc_ver="$(uny_latest_pkg_ver "$tc_pkg" 2>/dev/null || true)"
        if [[ -n "$tc_ver" ]]; then
            echo "unypkg/$tc_pkg/$tc_ver" >>"$pkgdir/meta/tchain"
        fi
    done

    uny_sanitize_rpath "$pkgdir"
    if command -v patchelf >/dev/null 2>&1; then
        uny_verify_rpath "$pkgdir" || return 1
    fi

    echo "Packages required by unypkg/$name/$ver_rev:"
    cat "$pkgdir/meta/rdep"

    rm -rf "/uny/build/$name"
    unset CPATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH LIBRARY_PATH LD_RUN_PATH LD_LIBRARY_PATH LDFLAGS ldflags CFLAGS CXXFLAGS CMAKE_PREFIX_PATH PKG_CONFIG_PATH PKG_CONFIG_LIBDIR manual_deps
    [[ $had_v -eq 1 ]] && set -v
    [[ $had_x -eq 1 ]] && set -x
}

#############################################################################################################################
### Chroot Build Lifecycle Functions

function uny_env_paths {
    set +vx
    if [[ -L /uny/nux && -d /uny/nux/bin ]]; then
        export PATH="/uny/nux/bin:/usr/bin:/bin:/usr/sbin:/sbin"
    elif [[ -f /uny/paths/bin ]]; then
        PATH="$(cat /uny/paths/bin):$(cat /uny/paths/sbin 2>/dev/null || true):/usr/bin:/usr/sbin"
        export PATH
    fi
    local glib_dir
    glib_dir="$(uny_latest_pkg_dir glibc 2>/dev/null || true)"
    if [[ -n "$glib_dir" ]]; then
        export LOCPATH="${glib_dir}/lib/locale"
        export I18NPATH="${glib_dir}/share/i18n"
    fi
    set -vx
}

function uny_register_paths {
    mkdir -p /uny/paths
    for usrpath in /uny/pkg/"$pkgname"/"$pkgver"/*; do
        pathtype=$(basename "$usrpath")
        case "$pathtype" in
            dep | meta | vdet | rdep | .uny) continue ;;
        esac
        [[ ! -f /uny/paths/$pathtype ]] && touch /uny/paths/"$pathtype"
        if grep -q "/$pkgname/[^/:]*" /uny/paths/"$pathtype"; then
            sed "s+/$pkgname/[^/:]*+/$pkgname/$pkgver+" -i /uny/paths/"$pathtype"
        else
            [[ ! $pkgname == "glibc" ]] && delim=":" || delim=""
            echo -n "$delim/uny/pkg/$pkgname/$pkgver/$pathtype" >>/uny/paths/"$pathtype"
        fi
    done
    uny_env_paths
}

function uny_unregister_paths {
    if [[ -d /uny/pkg/$pkgname/$pkgver ]]; then
        for usrpath in /uny/pkg/"$pkgname"/"$pkgver"/*; do
            case "$(basename "$usrpath")" in
                dep | meta | vdet | rdep | .uny) continue ;;
            esac
            pathtype=$(basename "$usrpath")
            if [[ -f /uny/paths/$pathtype ]] && grep -q "/$pkgname/[^/:]*" /uny/paths/"$pathtype"; then
                sed -z -e "s|:.[^:]*$pkgname/[^:]*||" -e "s/\n//g" -i /uny/paths/"$pathtype"
            fi
        done
        uny_env_paths
    fi
}

function uny_prepare_build {
    SECONDS=0
    if [[ -x /uny/nux/bin/m4 ]]; then
        export M4=/uny/nux/bin/m4
    elif command -v m4 >/dev/null 2>&1; then
        M4="$(command -v m4)"
        export M4
    fi
    shopt -s nocaseglob
    local src_match
    src_match="$(echo /sources/"$pkgname"-*.tar* | awk '{print $1}')"
    local upstream_ver
    upstream_ver="$(echo "$src_match" | sed -e "s|^.*/$pkgname-||" -e "s|-pollen\.tar\..*||" -e "s|\.tar\..*||")"
    if [[ "${UNY_PKG_REV:-}" != "" ]]; then
        pkgver="${upstream_ver}-${UNY_PKG_REV}"
    elif [[ "$upstream_ver" == *-[0-9]* ]]; then
        pkgver="$upstream_ver"
    else
        pkgver="${upstream_ver}-1"
    fi

    [[ ! -d /uny/build/logs ]] && mkdir -p /uny/build/logs
    LOG_FILE=/uny/build/logs/"$pkgname-$pkgver"-unypkg-build-$(date -u +"%Y-%m-%dT%H.%M.%SZ").log
    exec 3>&1 4>&2
    trap 'exec 2>&4 1>&3' 0 1 2 3 15
    exec > >(tee "$LOG_FILE") 2>&1
    set -vx

    if [[ ! $dont_clean == yes ]]; then
        # Preserve an already-installed package (has meta/rdep) during rebuild so
        # base/toolchain binaries (e.g. gcc/cc1, zstd) keep their runtime deps.
        if [[ -d /uny/pkg/"$pkgname"/"$pkgver" && ! -f /uny/pkg/"$pkgname"/"$pkgver"/meta/rdep ]]; then
            uny_unregister_paths
            rm -rf /uny/pkg/"$pkgname"/"$pkgver"
        fi
        rm -rf /sources/"$pkgname"*"$upstream_ver"
    fi
    cd /sources || exit 1
    if [[ ! -d "${pkgname}-${upstream_ver}" ]]; then
        tar --auto-compress -xf "$src_match"
    fi
    cd "$pkgname"-"$upstream_ver" || exit 1

    # Repair dangling symlinks from pollen tarballs pointing into pruned /uny/pkg/<dep>/<old-ver>/<relpath>.
    local sym target dep_pkg dep_rel latest_dir
    while IFS= read -r -d '' sym; do
        [[ -e "$sym" ]] && continue
        target="$(readlink "$sym" 2>/dev/null || true)"
        if [[ "$target" =~ ^/uny/pkg/([^/]+)/[^/]+/(.+)$ ]]; then
            dep_pkg="${BASH_REMATCH[1]}"
            dep_rel="${BASH_REMATCH[2]}"
            latest_dir="$(uny_latest_pkg_dir "$dep_pkg" 2>/dev/null || true)"
            if [[ -n "$latest_dir" && -e "${latest_dir}/${dep_rel}" ]]; then
                ln -sfn "${latest_dir}/${dep_rel}" "$sym"
                echo "Repaired dangling pollen symlink: $sym -> ${latest_dir}/${dep_rel}"
            fi
        fi
    done < <(find . -type l -print0)
}

function uny_use_temp_headers {
    set +vx
    if [[ -f /uny/paths/include-c-base ]]; then
        local c_inc cplus_inc
        c_inc="$(cat /uny/paths/include-c-base)"
        cplus_inc="$(cat /uny/paths/include-cplus-base)"
        export C_INCLUDE_PATH="${C_INCLUDE_PATH:+$C_INCLUDE_PATH:}$c_inc"
        export CPLUS_INCLUDE_PATH="${cplus_inc}:${CPLUS_INCLUDE_PATH}"
    fi
    set -vx
}

function uny_print_include_paths {
    set +vx
    echo "C_INCLUDE_PATH=$C_INCLUDE_PATH"
    echo "CPLUS_INCLUDE_PATH=$CPLUS_INCLUDE_PATH"
    set -vx
}

function uny_finish_build {
    shopt -u nocaseglob
    duration=$SECONDS
    echo "$((duration / 60)) minutes and $((duration % 60)) seconds elapsed."
    set +vx
    exec 2>&4 1>&3
}

function uny_strip_pkg {
    local target_dir="/uny/pkg/$pkgname/$pkgver"
    if [[ "$pkgname" == "*" ]]; then
        target_dir="/uny/pkg"
    fi
    local f dev_ino
    local -A seen_inodes=()
    while IFS= read -r -d '' f; do
        dev_ino="$(stat -c '%d:%i' "$f" 2>/dev/null || true)"
        if [[ -n "$dev_ino" ]]; then
            [[ -n "${seen_inodes[$dev_ino]:-}" ]] && continue
            seen_inodes["$dev_ino"]=1
        fi
        uny_is_elf "$f" || continue
        uny_atomic_strip "$f" "$target_dir"
    done < <(find "$target_dir" -type f -print0)
}

# Read DT_SONAME from an ELF shared object, falling back to its basename.
function uny_get_soname {
    local f="$1"
    local soname=""
    if command -v readelf >/dev/null 2>&1 && uny_is_elf "$f"; then
        soname="$(readelf -d "$f" 2>/dev/null | sed -n 's/.*(SONAME).*Shared library: \[\(.*\)\].*/\1/p' | head -n 1 || true)"
    fi
    if [[ -z "$soname" ]]; then
        soname="$(basename "$f")"
    fi
    printf '%s\n' "$soname"
}

# Resolve a SONAME provided by /uny/pkg/<dep_pkg>/<dep_ver> to its owning split name.
function uny_lookup_dep_split {
    local dep_pkg_dir="$1"
    local soname="$2"
    local target_base="${3:-}"
    local split=""
    if [[ -s "$dep_pkg_dir/meta/provides" ]]; then
        split="$(awk -v s="$soname" '$1 == s { print $2; exit }' "$dep_pkg_dir/meta/provides")"
        if [[ -z "$split" && -n "$target_base" && "$target_base" != "$soname" ]]; then
            split="$(awk -v s="$target_base" '$1 == s { print $2; exit }' "$dep_pkg_dir/meta/provides")"
        fi
    fi
    if [[ -n "$split" ]]; then
        printf '%s\n' "$split"
        return 0
    fi
    if [[ -e "$dep_pkg_dir/lib/$soname" || -L "$dep_pkg_dir/lib/$soname" ]]; then
        if [[ -s "$dep_pkg_dir/meta/rdep.lib" ]]; then
            printf 'lib\n'
            return 0
        fi
    fi
    printf 'run\n'
}

# Split /uny/pkg/<name>/<ver_rev> into run, optional :lib / uny_lib_splits, -dev, -doc, and -src .tar.zst archives.
# Emits meta/provides and per-split meta/rdep.<split>.
# Usage: uny_pack_split_fruits <pkgname> <ver_rev> <output_dir>
function uny_pack_split_fruits {
    local name="$1"
    local ver_rev="$2"
    local out_dir="$3"
    local src_dir="/uny/pkg/$name/$ver_rev"
    [[ -d "$src_dir" ]] || return 1

    mkdir -p "$out_dir" "$src_dir/meta"
    local work_dir
    work_dir="$(mktemp -d)"

    # Parse optional uny_lib_splits (lines of "<split_name>: <glob1> [glob2 ...]")
    local -a named_split_order=()
    local -A named_split_globs=()
    if [[ -n "${uny_lib_splits:-}" ]]; then
        local sline sname sglobs
        while IFS= read -r sline || [[ -n "$sline" ]]; do
            sline="${sline%%#*}"
            sline="${sline#"${sline%%[![:space:]]*}"}"
            sline="${sline%"${sline##*[![:space:]]}"}"
            [[ -n "$sline" && "$sline" == *:* ]] || continue
            sname="${sline%%:*}"
            sname="${sname%"${sname##*[![:space:]]}"}"
            sglobs="${sline#*:}"
            sglobs="${sglobs#"${sglobs%%[![:space:]]*}"}"
            [[ -n "$sname" && -n "$sglobs" ]] || continue
            if [[ -z "${named_split_globs[$sname]:-}" ]]; then
                named_split_order+=("$sname")
            fi
            named_split_globs["$sname"]="${named_split_globs[$sname]:+${named_split_globs[$sname]} }${sglobs}"
        done <<<"$uny_lib_splits"
    fi

    local -A split_has_files=()
    local -A soname_to_split=()
    local -a provides_lines=()
    local -a lib_splits_present=()
    local -A lib_splits_seen=()
    local -a dep_symlinks=()

    # Step 1: Classify every file/symlink into run, lib, lib-*, dev, or doc.
    # Defer dep/ symlinks and generated meta/{provides,rdep.*} until Step 2.
    local f rel bucket dst_root matched sname pat
    while IFS= read -r -d '' f; do
        rel="${f#"$src_dir/"}"
        case "$rel" in
            dep/*)
                dep_symlinks+=("$rel")
                continue
                ;;
            meta/provides | meta/rdep.* | meta/splits)
                continue
                ;;
        esac

        bucket="run"
        case "$rel" in
            include | include/* | lib/pkgconfig | lib/pkgconfig/* | share/pkgconfig | share/pkgconfig/* | share/aclocal | share/aclocal/* | lib/cmake | lib/cmake/* | lib/*.a | lib/*.la)
                bucket="dev"
                ;;
            lib/*.o)
                if [[ "$rel" != lib/*/* ]]; then
                    bucket="dev"
                fi
                ;;
            lib/*.so)
                if [[ "$rel" != lib/*/* ]]; then
                    if [[ -L "$f" ]]; then
                        local so_link_tgt
                        so_link_tgt="$(readlink "$f" 2>/dev/null || true)"
                        case "$so_link_tgt" in
                            *.so.*) bucket="dev" ;;
                        esac
                    elif ! uny_is_elf "$f"; then
                        # GNU ld linker script (e.g. glibc's lib/libc.so, lib/libm.so)
                        bucket="dev"
                    fi
                fi
                ;;
            share/man | share/man/* | share/doc | share/doc/* | share/info | share/info/*)
                bucket="doc"
                ;;
        esac

        if [[ "$bucket" == "run" ]]; then
            matched=0
            local _had_noglob=0
            [[ $- == *f* ]] && _had_noglob=1
            set -f
            for sname in "${named_split_order[@]}"; do
                for pat in ${named_split_globs[$sname]}; do
                    # shellcheck disable=SC2254
                    case "$rel" in
                        $pat)
                            bucket="$sname"
                            matched=1
                            break 2
                            ;;
                    esac
                done
            done
            [[ "$_had_noglob" -eq 0 ]] && set +f
            if [[ "$matched" -eq 0 ]]; then
                case "$rel" in
                    lib/*.so | lib/*.so.* | lib/gconv | lib/gconv/*)
                        bucket="lib"
                        ;;
                esac
            fi
        fi

        dst_root="$work_dir/split/$bucket"
        mkdir -p "$(dirname "$dst_root/$rel")"
        cp -al "$f" "$dst_root/$rel" 2>/dev/null || cp -a "$f" "$dst_root/$rel"
        split_has_files["$bucket"]=1

        if [[ "$bucket" == "lib" || "$bucket" == lib-* ]]; then
            if [[ -z "${lib_splits_seen[$bucket]:-}" ]]; then
                lib_splits_seen["$bucket"]=1
                lib_splits_present+=("$bucket")
            fi
            case "$rel" in
                *.so | *.so.*)
                    if [[ ! -L "$f" ]] && uny_is_elf "$f"; then
                        local so_name
                        so_name="$(uny_get_soname "$f")"
                        soname_to_split["$so_name"]="$bucket"
                        provides_lines+=("${so_name}	${bucket}")
                    elif [[ -L "$f" ]]; then
                        local base_so
                        base_so="$(basename "$f")"
                        if [[ -z "${soname_to_split[$base_so]:-}" ]]; then
                            soname_to_split["$base_so"]="$bucket"
                        fi
                    fi
                    ;;
            esac
        fi
    done < <(find "$src_dir" -mindepth 1 \( -type f -o -type l \) -print0)

    # Step 2: Write meta/provides (in $src_dir and copy into :lib* and :dev splits).
    : >"$src_dir/meta/provides"
    if [[ ${#provides_lines[@]} -gt 0 ]]; then
        printf '%s\n' "${provides_lines[@]}" | sort -u >"$src_dir/meta/provides"
        local ls
        for ls in "${lib_splits_present[@]}"; do
            mkdir -p "$work_dir/split/$ls/meta"
            cp -f "$src_dir/meta/provides" "$work_dir/split/$ls/meta/provides"
        done
        if [[ -n "${split_has_files[dev]:-}" ]]; then
            mkdir -p "$work_dir/split/dev/meta"
            cp -f "$src_dir/meta/provides" "$work_dir/split/dev/meta/provides"
        fi
    else
        rm -f "$src_dir/meta/provides"
    fi

    # Step 3: Per-split ELF DT_NEEDED scan, dep/ symlink copy, and meta/rdep.<split> generation.
    rm -f "$src_dir/meta/rdep."*
    local -a active_runtime_splits=()
    if [[ -n "${split_has_files[run]:-}" ]]; then
        active_runtime_splits+=("run")
    fi
    for ls in "${lib_splits_present[@]}"; do
        active_runtime_splits+=("$ls")
    done

    local sp sp_root
    for sp in "${active_runtime_splits[@]}"; do
        sp_root="$work_dir/split/$sp"
        local -A sp_rdeps=()
        local -A sp_seen_sonames=()
        local -a sp_soname_queue=()
        local elf_f needed_so

        if command -v readelf >/dev/null 2>&1; then
            while IFS= read -r -d '' elf_f; do
                uny_is_elf "$elf_f" || continue
                while IFS= read -r needed_so; do
                    [[ -n "$needed_so" ]] && sp_soname_queue+=("$needed_so")
                done < <(readelf -d "$elf_f" 2>/dev/null | sed -n 's/.*(NEEDED).*Shared library: \[\(.*\)\].*/\1/p')
            done < <(find "$sp_root" -path "$sp_root/meta" -prune -o -path "$sp_root/dep" -prune -o -type f -print0)
        fi

        local cur_so target_path dep_rel dep_pkg_ver dep_split own_split trans_so
        while [[ ${#sp_soname_queue[@]} -gt 0 ]]; do
            cur_so="${sp_soname_queue[0]}"
            sp_soname_queue=("${sp_soname_queue[@]:1}")
            [[ -n "$cur_so" && -z "${sp_seen_sonames[$cur_so]:-}" ]] || continue
            sp_seen_sonames["$cur_so"]=1
            [[ "$cur_so" == ld-linux* ]] && continue

            # Intra-package library split dependency
            own_split="${soname_to_split[$cur_so]:-}"
            if [[ -n "$own_split" ]]; then
                if [[ "$own_split" != "$sp" ]]; then
                    sp_rdeps["${name}/${ver_rev}:${own_split}"]=1
                fi
                continue
            fi

            # External dependency resolved through $src_dir/dep/<soname>
            if [[ -L "$src_dir/dep/$cur_so" || -e "$src_dir/dep/$cur_so" ]]; then
                mkdir -p "$sp_root/dep"
                cp -a "$src_dir/dep/$cur_so" "$sp_root/dep/$cur_so"
                target_path="$(readlink -f "$src_dir/dep/$cur_so" 2>/dev/null || true)"
                if [[ "$target_path" == /pkg/* ]]; then
                    target_path="/uny${target_path}"
                fi
                if [[ "$target_path" == /uny/pkg/* ]]; then
                    dep_rel="${target_path#/uny/pkg/}"
                    dep_pkg_ver="$(printf '%s\n' "$dep_rel" | cut -d/ -f1,2)"
                    if [[ "$dep_pkg_ver" != "${name}/${ver_rev}" ]]; then
                        dep_split="$(uny_lookup_dep_split "/uny/pkg/$dep_pkg_ver" "$cur_so" "$(basename "$target_path")")"
                        sp_rdeps["${dep_pkg_ver}:${dep_split}"]=1
                    fi
                fi
                if [[ -n "$target_path" && -e "$target_path" ]] && command -v readelf >/dev/null 2>&1; then
                    while IFS= read -r trans_so; do
                        [[ -n "$trans_so" && -z "${sp_seen_sonames[$trans_so]:-}" ]] && sp_soname_queue+=("$trans_so")
                    done < <(readelf -d "$target_path" 2>/dev/null | sed -n 's/.*(NEEDED).*Shared library: \[\(.*\)\].*/\1/p')
                fi
            fi
        done

        # For :run, depend on all library splits of this package and explicit uny_rdeps as :run.
        if [[ "$sp" == "run" ]]; then
            for ls in "${lib_splits_present[@]}"; do
                sp_rdeps["${name}/${ver_rev}:${ls}"]=1
            done
            if [[ -n "${uny_rdeps[*]:-}" ]]; then
                local er er_pkg_part er_sp er_ver
                for er in "${uny_rdeps[@]}"; do
                    er="${er#unypkg/}"
                    if [[ "$er" == *:* ]]; then
                        er_pkg_part="${er%:*}"
                        er_sp="${er##*:}"
                        if [[ "$er_pkg_part" == */* ]]; then
                            sp_rdeps["${er_pkg_part}:${er_sp}"]=1
                        else
                            er_ver="$(uny_latest_pkg_ver "$er_pkg_part" 2>/dev/null || true)"
                            [[ -n "$er_ver" ]] && sp_rdeps["${er_pkg_part}/${er_ver}:${er_sp}"]=1
                        fi
                    elif [[ "$er" == */* ]]; then
                        sp_rdeps["${er}:run"]=1
                    else
                        er_ver="$(uny_latest_pkg_ver "$er" 2>/dev/null || true)"
                        [[ -n "$er_ver" ]] && sp_rdeps["${er}/${er_ver}:run"]=1
                    fi
                done
            fi
        fi

        mkdir -p "$sp_root/meta"
        : >"$sp_root/meta/rdep.${sp}"
        if [[ ${#sp_rdeps[@]} -gt 0 ]]; then
            printf '%s\n' "${!sp_rdeps[@]}" | sort -u >"$sp_root/meta/rdep.${sp}"
        fi
        cp -f "$sp_root/meta/rdep.${sp}" "$src_dir/meta/rdep.${sp}"
    done

    # Step 4: Pack tarballs for every non-empty split.
    local -a produced=()
    local -a ordered_splits=()
    if [[ -n "${split_has_files[run]:-}" ]]; then
        ordered_splits+=("run")
    fi
    for ls in "${lib_splits_present[@]}"; do
        ordered_splits+=("$ls")
    done
    if [[ -n "${split_has_files[dev]:-}" ]]; then
        ordered_splits+=("dev")
    fi
    if [[ -n "${split_has_files[doc]:-}" ]]; then
        ordered_splits+=("doc")
    fi

    # Ensure at least run exists even if everything was classified into lib/dev/doc
    if [[ -z "${split_has_files[run]:-}" && -d "$work_dir/split/run" ]]; then
        ordered_splits=("run" "${ordered_splits[@]}")
    fi

    local out_tar
    for sp in "${ordered_splits[@]}"; do
        sp_root="$work_dir/split/$sp"
        [[ -d "$sp_root" ]] || continue
        if [[ "$sp" == "run" ]]; then
            out_tar="${name}-${ver_rev}.tar.zst"
        else
            out_tar="${name}-${sp}-${ver_rev}.tar.zst"
        fi
        if find "$sp_root" -mindepth 1 -maxdepth 1 -print -quit | grep -q .; then
            tar --zstd -cpf "$out_dir/$out_tar" -C "$sp_root" .
            produced+=("$out_tar")
        fi
    done

    local base_ver="${ver_rev%-*}"
    local src_archive=""
    local src_out="$out_dir/${name}-src-${ver_rev}.tar.zst"
    if [[ -f "/uny/sources/${name}-${base_ver}.tar.zst" ]]; then
        local src_size
        src_size="$(stat -c%s "/uny/sources/${name}-${base_ver}.tar.zst" 2>/dev/null || echo 0)"
        if [[ "$src_size" -lt 2000000000 ]]; then
            cp -a "/uny/sources/${name}-${base_ver}.tar.zst" "$src_out"
            produced+=("${name}-src-${ver_rev}.tar.zst")
        else
            echo "WARNING: skipping ${name}-src-${ver_rev}.tar.zst (${src_size} bytes >= 2GB GitHub limit)" >&2
        fi
    else
        src_archive="$(find /uny/sources -maxdepth 1 -type f -name "${name}-${base_ver}.tar.*" | head -n 1)"
        if [[ -n "$src_archive" && -f "$src_archive" ]]; then
            local src_unpack="$work_dir/src_unpack"
            mkdir -p "$src_unpack"
            tar --auto-compress -xf "$src_archive" -C "$src_unpack"
            tar --zstd -cpf "$src_out" -C "$src_unpack" .
            local src_size
            src_size="$(stat -c%s "$src_out" 2>/dev/null || echo 0)"
            if [[ "$src_size" -lt 2000000000 ]]; then
                produced+=("${name}-src-${ver_rev}.tar.zst")
            else
                echo "WARNING: skipping ${name}-src-${ver_rev}.tar.zst (${src_size} bytes >= 2GB GitHub limit)" >&2
                rm -f "$src_out"
            fi
        fi
    fi

    (
        cd "$out_dir" || exit 1
        sha256sum "${produced[@]}" >"${name}-${ver_rev}.sha256"
    )
    rm -rf "$work_dir"
}

if [[ "${x:-}" == "yes" ]]; then
    set -x
    x=""
fi
if [[ "${v:-}" == "yes" ]]; then
    set -v
    v=""
fi
