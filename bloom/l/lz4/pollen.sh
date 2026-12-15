#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="lz4"

pkggit="https://github.com/lz4/lz4.git refs/tags/*"

tag_filter="v[0-9.]+$"

gitdepth="--depth=1"
