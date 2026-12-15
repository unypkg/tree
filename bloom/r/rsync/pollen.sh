#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="rsync"

pkggit="https://github.com/rsyncproject/rsync.git refs/tags/*"

tag_filter="v[0-9.]+$"

gitdepth="--depth=1"
