#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="procps"

pkggit="https://gitlab.com/procps-ng/procps.git refs/tags/*"

tag_filter="v[0-9.]+$"

gitdepth="--depth=1"
