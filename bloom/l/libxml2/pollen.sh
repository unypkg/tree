#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libxml2"

pkggit="https://github.com/GNOME/libxml2.git refs/tags/v*"

tag_filter="v[0-9.]*$"

gitdepth="--depth=1"
