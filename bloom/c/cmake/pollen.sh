#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="cmake"

pkggit="https://gitlab.kitware.com/cmake/cmake.git refs/tags/*"

tag_filter="v[0-9.]+$"

gitdepth="--depth=1"
