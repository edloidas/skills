#!/usr/bin/env bash
# resolve-tmp.sh — hands each outsider question its own directory. Agents running in
# parallel share a session and a TMPDIR, so a repeated path sends one run's question
# under the other's name.

. "$(dirname "$0")/../../lib/assert.sh"
. "$(dirname "$0")/../../lib/fixture.sh"

RESOLVE="skills/outsider/scripts/resolve-tmp.sh"

test_two_calls_return_two_existing_directories() {
  local first second
  run bash "$(script "$RESOLVE")"
  assert_eq 0 "$STATUS" "exit status"
  first="$STDOUT"
  run bash "$(script "$RESOLVE")"
  second="$STDOUT"
  [ -d "$first" ] || fail "not a directory: $first"
  [ -d "$second" ] || fail "not a directory: $second"
  [ "$first" != "$second" ] || fail "both calls returned $first"
}

# Compared against the sandbox path, which can hold a double slash of its own: macOS sets
# TMPDIR with a trailing one.
test_a_trailing_slash_on_tmpdir_is_not_doubled() {
  local root="${TMPDIR%/}"
  TMPDIR="$root/" run bash "$(script "$RESOLVE")"
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "$root/outsider-" "output"
}

run_tests
