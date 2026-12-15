#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="liburing"

pkggit="https://github.com/axboe/liburing.git refs/tags/*"

tag_filter="liburing-[0-9.]+$"

gitdepth="--depth=1"
