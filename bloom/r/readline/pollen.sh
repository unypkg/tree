#!/usr/bin/env bash

# shellcheck disable=SC2034,SC2154

pkgname="readline"

pkggit="https://https.git.savannah.gnu.org/git/readline.git refs/tags/readline-[0-9.]*"

tag_filter="readline-[0-9]+(\.[0-9]+)+$"

gitdepth="--depth=1"
