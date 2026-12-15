#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="boost"

pkggit="https://github.com/boostorg/boost.git refs/tags/*"

tag_filter="boost-[0-9.]+$"

gitdepth="--depth=1"
