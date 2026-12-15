#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="libnftnl"

pkggit="https://git.netfilter.org/libnftnl refs/tags/*"

tag_filter="libnftnl-[0-9.]+$"

gitdepth="--depth=1"
