#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libwebp"

pkggit="https://chromium.googlesource.com/webm/libwebp refs/tags/*"

tag_filter="v[0-9.]*$"

gitdepth="--depth=1"
