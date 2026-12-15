#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="systemd"

pkggit="https://github.com/systemd/systemd.git refs/tags/*"

tag_filter="v[0-9.]+$"

gitdepth="--depth=1"
