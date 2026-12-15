#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libxslt"

pkggit="https://gitlab.gnome.org/GNOME/libxslt.git refs/tags/*"

tag_filter="v[0-9.]+$"

gitdepth="--depth=1"
