#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libzip"

pkggit="https://github.com/nih-at/libzip.git refs/tags/*"

tag_filter="v[0-9.]+$"

gitdepth="--depth=1"
