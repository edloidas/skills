#!/usr/bin/env bash
# Create a fresh temp directory for one outsider question.
# Outputs its path without a trailing newline. Every call returns a new one, so
# parallel runs never write to the same question file.
# Usage: bash <skill-dir>/scripts/resolve-tmp.sh
set -euo pipefail

root="${TMPDIR:-/tmp}"
dir="$(mktemp -d "${root%/}/outsider-XXXXXX")"
printf '%s' "$dir"
