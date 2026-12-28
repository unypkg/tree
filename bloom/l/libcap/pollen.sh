#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libcap"

pkggit="https://git.kernel.org/pub/scm/libs/libcap/libcap.git refs/tags/libcap-[0-9.]*"

tag_filter="^refs/tags/libcap-[0-9]+\.[0-9]+$"

gitdepth="--depth=1"
