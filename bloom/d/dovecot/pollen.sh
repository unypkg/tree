#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="dovecot"

pkggit="https://github.com/dovecot/core.git refs/tags/*"

tag_filter="refs/tags/[0-9]+\.[0-9]+(\.[0-9]+)*$"

gitdepth="--depth=1"
