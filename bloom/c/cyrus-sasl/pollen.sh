#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="cyrus-sasl"

pkggit="https://github.com/cyrusimap/cyrus-sasl refs/tags/*"

tag_filter="cyrus-sasl-[0-9.]+$"

gitdepth="--depth=1"
