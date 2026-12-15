#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="nftables"

pkggit="https://git.netfilter.org/nftables refs/tags/*"

tag_filter="v[0-9.]+$"

gitdepth="--depth=1"
