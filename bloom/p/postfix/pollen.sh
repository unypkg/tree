#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="postfix"

pkggit="https://github.com/vdukhovni/postfix.git refs/tags/*"

tag_filter="v[0-9]+\.[0-9.]+$"

gitdepth="--depth=1"
