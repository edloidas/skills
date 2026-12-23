#!/usr/bin/env bash
# tsconfig-check.mjs — two things fail silently here. A compiler older than 7
# accepts what 7 removed, so an audit that trusts it says KEEP for an option that
# breaks the upgrade; those cases use a stub compiler replaying real tsc output.
# And main() may not run at all. Skills are installed by symlink, and a guard that compares argv[1] to a
# realpath'd import.meta.url skips the audit and exits 0 — indistinguishable from
# a clean report.

. "$(dirname "$0")/../../lib/assert.sh"
. "$(dirname "$0")/../../lib/fixture.sh"

# PATH is deliberately left alone: this is the one script under test that is not
# bash, and the sandbox tool list carries no node.
SKILL_DIR="skills/tsconfig-audit"
CHECK="$SKILL_DIR/scripts/tsconfig-check.mjs"

# An empty directory, so a guard that fired reports the missing tsconfig and a
# guard that did not says nothing.
test_runs_when_invoked_through_the_real_path() {
  run node "$(script "$CHECK")"
  assert_eq 2 "$STATUS" "exit status"
  assert_contains "$STDERR" "No tsconfig found" "stderr"
}

# The shape a skill is actually installed in: ~/.claude/skills/<name> links to
# ~/.agents/skills/<name>, which links on to the checkout.
test_runs_when_invoked_through_a_symlink_chain() {
  ln -s "$(script "$SKILL_DIR")" hop1
  ln -s "$PWD/hop1" hop2
  run node hop2/scripts/tsconfig-check.mjs
  assert_eq 2 "$STATUS" "exit status"
  assert_contains "$STDERR" "No tsconfig found" "stderr"
}

# The other half of the guard: importing the helpers must not start an audit.
test_importing_the_module_does_not_run_the_audit() {
  ln -s "$(script "$SKILL_DIR")" hop1
  printf "await import('file://%s/hop1/scripts/tsconfig-check.mjs')\nconsole.log('imported')\n" "$PWD" > importer.mjs
  run node importer.mjs
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "imported" "stdout"
  assert_not_contains "$STDERR" "No tsconfig found" "stderr"
}

# fake_tsc <version> — stdin is what `--noEmit` prints.
fake_tsc() {
  cat > diagnostics.txt
  cat > tsc <<EOF
#!/usr/bin/env bash
case " \$* " in
  *" --version "*) echo "Version $1" ;;
  *" --showConfig "*) echo '{"files":[]}' ;;
  *) cat "$PWD/diagnostics.txt"; [ ! -s "$PWD/diagnostics.txt" ] ;;
esac
EOF
  chmod +x tsc
}

audit() {
  run node "$(script "$CHECK")" tsconfig.json --json --tsc "$PWD/tsc"
}

# <option> -> "action reason severity"
finding() {
  printf '%s' "$STDOUT" | jq -r --arg o "$1" '.findings[] | select(.option == $o) | "\(.action) \(.reason) \(.severity)"'
}

removed_config() {
  cat > tsconfig.json <<'EOF'
{ "compilerOptions": {
  "baseUrl": "./src", "paths": { "@app/*": ["app/*"] }, "moduleResolution": "node",
  "downlevelIteration": true, "target": "ES5", "module": "none", "esModuleInterop": false,
  "charset": "utf8", "strict": true, "types": [] } }
EOF
}

assert_removals_reported() {
  assert_eq 1 "$STATUS" "exit status"
  assert_eq "remove removed-in-ts7 error" "$(finding baseUrl)" "baseUrl"
  assert_eq "replace removed-in-ts7 error" "$(finding paths)" "paths"
  assert_eq "remove removed-in-ts7 error" "$(finding downlevelIteration)" "downlevelIteration"
  assert_eq "replace removed-value error" "$(finding moduleResolution)" "moduleResolution"
  assert_eq "replace removed-value error" "$(finding target)" "target"
  assert_eq "replace removed-value error" "$(finding module)" "module"
  assert_eq "replace removed-value error" "$(finding esModuleInterop)" "esModuleInterop"
  assert_eq "remove legacy-removed error" "$(finding charset)" "charset"
  assert_eq "keep keep-list info" "$(finding strict)" "strict"
  assert_contains "$STDOUT" '\"paths\": {\"*\": [\"./src/*\"]}' "baseUrl suggestion"
}

# 5.9 says nothing about any of them except the option it removed itself.
test_ts5_reports_what_7_removed() {
  removed_config
  fake_tsc 5.9.3 <<'EOF'
tsconfig.json(5,3): error TS5102: Option 'charset' has been removed. Please remove it from your configuration.
EOF
  audit
  assert_removals_reported
}

# With `ignoreDeprecations: "6.0"` a 6.x compiler is as silent as 5.9.
test_ts6_with_deprecations_silenced_reports_what_7_removed() {
  removed_config
  fake_tsc 6.0.3 < /dev/null
  audit
  assert_removals_reported
}

# An option the data file does not know, so only the diagnostic can report it.
test_ts6_deprecation_diagnostics_are_read() {
  echo '{ "compilerOptions": { "futureOption": true, "futureMode": "old", "types": [] } }' > tsconfig.json
  fake_tsc 6.0.3 <<'EOF'
tsconfig.json(1,24): error TS5101: Option 'futureOption' is deprecated and will stop functioning in TypeScript 7.0. Specify compilerOption '"ignoreDeprecations": "6.0"' to silence this error.
  Visit https://aka.ms/ts6 for migration information.
tsconfig.json(1,50): error TS5107: Option 'futureMode=old' is deprecated and will stop functioning in TypeScript 7.0. Specify compilerOption '"ignoreDeprecations": "6.0"' to silence this error.
EOF
  audit
  assert_eq "remove removed-in-ts7 error" "$(finding futureOption)" "TS5101"
  assert_eq "replace removed-value error" "$(finding futureMode)" "TS5107"
}

test_a_deprecation_for_a_later_major_is_not_a_removal() {
  echo '{ "compilerOptions": { "strict": true, "types": [] } }' > tsconfig.json
  fake_tsc 7.4.0 <<'EOF'
tsconfig.json(1,24): error TS5101: Option 'strict' is deprecated and will stop functioning in TypeScript 8.0. Specify compilerOption '"ignoreDeprecations": "7.0"' to silence this error.
EOF
  audit
  assert_eq 0 "$STATUS" "exit status"
  assert_eq "keep keep-list info" "$(finding strict)" "strict"
}

# A 7.x compiler is the authority: the data file never overrules it.
test_ts7_silence_is_not_overruled_by_the_data_file() {
  removed_config
  fake_tsc 7.0.2 < /dev/null
  audit
  assert_eq "keep external-consumer warning" "$(finding baseUrl)" "baseUrl"
}

test_values_7_accepts_are_not_reported_as_removed() {
  echo '{ "compilerOptions": { "target": "ES2022", "module": "NodeNext", "moduleResolution": "NodeNext", "types": [] } }' > tsconfig.json
  fake_tsc 5.9.3 < /dev/null
  audit
  assert_eq 0 "$STATUS" "exit status"
}

run_tests
