#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="zstd"

pkggit="https://github.com/facebook/zstd.git refs/tags/v[0-9.]*"

tag_filter="v[0-9]+(\.[0-9]+)+$"

gitdepth="--depth=1"
