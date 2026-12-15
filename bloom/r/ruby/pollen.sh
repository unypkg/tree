#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="ruby"

pkggit="https://github.com/ruby/ruby.git refs/tags/*"

tag_filter="v[0-9.]+$"

gitdepth="--depth=1"

pkg_fetch() {
    latest_head="$(git ls-remote --refs --tags --sort="v:refname" https://github.com/ruby/ruby.git "refs/tags/*" | grep -E "$tag_filter" | tail --lines=1)"
    latest_ver="$(echo "$latest_head" | sed -e 's|.*/||' -e 's|^v||')"
    latest_commit_id="$(echo "$latest_head" | cut -f1)"
    export latest_commit_id

    local minor_ver="${latest_ver%.*}"
    local tarball="ruby-${latest_ver}.tar.xz"
    rm -rf "ruby-${latest_ver}" "${tarball}" "ruby-${latest_ver}.tar.zst"
    curl -fsSL "https://cache.ruby-lang.org/pub/ruby/${minor_ver}/${tarball}" -o "${tarball}"
    tar -xf "${tarball}"
    rm -f "${tarball}"
    chown -R root:root "ruby-${latest_ver}"
    if [[ "${UNY_ARCHIVE_FORMAT:-zst}" == "zst" ]]; then
        tar --zstd -cf "ruby-${latest_ver}.tar.zst" "ruby-${latest_ver}"
    else
        XZ_OPT="--threads=0" tar -cJpf "ruby-${latest_ver}.tar.xz" "ruby-${latest_ver}"
    fi
    rm -rf "ruby-${latest_ver}"
    version_details
}
