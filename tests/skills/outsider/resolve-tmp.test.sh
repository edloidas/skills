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

test_directory_sits_under_tmpdir_with_no_double_slash() {
  TMPDIR="$TMPDIR/" run bash "$(script "$RESOLVE")"
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "/outsider-" "output"
  assert_not_contains "$STDOUT" "//" "output"
}

run_tests
