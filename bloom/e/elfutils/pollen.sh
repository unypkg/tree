#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="elfutils"

pkggit="https://sourceware.org/git/elfutils.git refs/tags/*"

tag_filter="elfutils-[0-9.]+$"

gitdepth="--depth=1"
