#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="openssl"

pkggit="https://github.com/openssl/openssl.git refs/tags/openssl-*"

if [[ -n "${openssl_series:-}" ]]; then
    _oss_esc="${openssl_series//./\\.}"
    tag_filter="openssl-${_oss_esc}\\.[0-9]+$"
else
    tag_filter="openssl-[0-9.]*$"
fi

gitdepth="--depth=1"
