#!/usr/bin/env sh
# Pure POSIX helper for parsing assortments/*.fruits files.

# Print full package specs (one per line), stripping comments and whitespace.
uny_assortment_specs() {
    _file="$1"
    [ -f "$_file" ] || return 1
    awk '
        {
            sub(/#.*/, "")
            gsub(/^[[:space:]]+|[[:space:]]+$/, "")
            if ($0 != "") print $0
        }
    ' "$_file"
}

# Print base package names (with /<series> and :<split> stripped), one per line.
uny_assortment_pkgs() {
    _file="$1"
    uny_assortment_specs "$_file" | awk '
        {
            sub(/[:/].*/, "")
            if ($0 != "") print $0
        }
    ' | sort -u
}
