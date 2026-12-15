#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libinjection"

pkggit="https://github.com/libinjection/libinjection.git refs/tags/*"

tag_filter="v[0-9.]+$"

gitdepth="--depth=1"
