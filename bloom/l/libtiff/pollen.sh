#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libtiff"

pkggit="https://gitlab.com/libtiff/libtiff.git refs/tags/*"

tag_filter="v[0-9.]+$"

gitdepth="--depth=1"
