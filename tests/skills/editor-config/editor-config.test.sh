#!/usr/bin/env bash
# editor-config.sh — merges bundled settings into files the user already has.
# The cases that matter are the ones where a wrong answer costs the user data: a
# string value read as a comment, and a file overwritten from a result that
# never parsed.

. "$(dirname "$0")/../../lib/assert.sh"
. "$(dirname "$0")/../../lib/fixture.sh"

EDITOR_CONFIG="skills/editor-config/scripts/editor-config.sh"

apply() {
  run bash "$(script "$EDITOR_CONFIG")" --yes "$@"
}

vscode_settings() {
  mkdir -p .vscode
  cat > .vscode/settings.json
}

setting() {
  jq -r --arg key "$1" '.[$key]' .vscode/settings.json
}

test_missing_files_are_written_verbatim() {
  apply zed vscode
  assert_eq 0 "$STATUS" "exit status"
  assert_eq "" "$(diff "$REPO_ROOT/skills/editor-config/assets/zed/settings.json" .zed/settings.json)" "zed settings"
  assert_eq "" "$(diff "$REPO_ROOT/skills/editor-config/assets/vscode/extensions.json" .vscode/extensions.json)" "extensions"
}

test_dry_run_writes_nothing() {
  run bash "$(script "$EDITOR_CONFIG")" --dry-run zed vscode
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Write      .zed/settings.json" "plan"
  assert_no_file .zed
  assert_no_file .vscode
}

test_merge_keeps_user_keys_and_our_values_win() {
  vscode_settings <<'EOF'
{ "editor.tabSize": 3, "js/ts.experimental.useTsgo": false }
EOF
  apply vscode
  assert_eq 0 "$STATUS" "exit status"
  assert_eq 3 "$(setting editor.tabSize)" "user key"
  assert_eq true "$(setting js/ts.experimental.useTsgo)" "our key"
}

test_a_second_run_is_identical() {
  apply vscode
  apply vscode
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Nothing to do" "output"
}

# The comment forces the JSONC path; without it jq reads the file directly.
test_strings_that_look_like_comments_survive() {
  vscode_settings <<'EOF'
{
  // a comment
  "docs": "https://example.com/a//b", // trailing comment
  "glob": "**/dist/**",
  "open": "/* not a comment",
  "close": "still here */",
  /* block
     comment */
  "quoted": "say \"hi\" // not a comment",
  "backslash": "C:\\"
}
EOF
  apply vscode
  assert_eq 0 "$STATUS" "exit status"
  assert_eq "https://example.com/a//b" "$(setting docs)" "URL"
  assert_eq "**/dist/**" "$(setting glob)" "glob"
  assert_eq "/* not a comment" "$(setting open)" "comment opener in a string"
  assert_eq "still here */" "$(setting close)" "comment closer in a string"
  assert_eq 'say "hi" // not a comment' "$(setting quoted)" "escaped quotes"
  assert_eq 'C:\' "$(setting backslash)" "trailing backslash"
}

test_glob_keys_survive() {
  vscode_settings <<'EOF'
{
  // hidden
  "files.exclude": { "**/dist/**": true, "**/*.map": true }
}
EOF
  apply vscode
  assert_eq 0 "$STATUS" "exit status"
  assert_eq '["**/*.map","**/dist/**"]' "$(jq -c '."files.exclude" | keys' .vscode/settings.json)" "glob keys"
}

test_trailing_commas_are_accepted() {
  vscode_settings <<'EOF'
{
  "list": [1, 2, ],
  "text": "a,]",
  "last": { "x": 1, /* why */ },
}
EOF
  apply vscode
  assert_eq 0 "$STATUS" "exit status"
  assert_eq '[1,2]' "$(jq -c .list .vscode/settings.json)" "array"
  assert_eq 'a,]' "$(setting text)" "comma inside a string"
  assert_eq 1 "$(jq .last.x .vscode/settings.json)" "object"
}

test_an_unparseable_target_blocks_the_run_unchanged() {
  local before
  vscode_settings <<'EOF'
{ "a": 1 "b": 2 }
EOF
  before="$(cat .vscode/settings.json)"
  apply zed vscode
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "ParseError  .vscode/settings.json" "plan"
  assert_eq "$before" "$(cat .vscode/settings.json)" "target"
  assert_no_file .zed
}

test_an_empty_target_is_a_parse_error_not_a_write() {
  vscode_settings < /dev/null
  apply vscode
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "ParseError" "plan"
}

# jq answers the plan, then produces nothing for the merge in the write phase.
test_a_failed_merge_leaves_the_file_unchanged() {
  local real_jq before
  real_jq="$(command -v jq)"
  vscode_settings <<'EOF'
{ "editor.tabSize": 3 }
EOF
  before="$(cat .vscode/settings.json)"
  mkdir bin
  cat > bin/jq <<EOF
#!/usr/bin/env bash
if [ "\$1" = "-n" ]; then
  echo x >> "$PWD/merges"
  # Plan merges both files; the third merge is the first write.
  [ "\$(wc -l < "$PWD/merges")" -gt 2 ] && exit 0
fi
exec "$real_jq" "\$@"
EOF
  chmod +x bin/jq
  mkdir -p .vscode
  echo '{"recommendations":["a.b"]}' > .vscode/extensions.json
  PATH="$PWD/bin:$PATH" apply vscode
  assert_eq 1 "$STATUS" "exit status"
  assert_eq "$before" "$(cat .vscode/settings.json)" "target"
}

test_extensions_are_unioned() {
  mkdir -p .vscode
  cat > .vscode/extensions.json <<'EOF'
{
  // team picks
  "recommendations": ["b.b", "a.a", "b.b"],
}
EOF
  apply vscode
  assert_eq 0 "$STATUS" "exit status"
  assert_eq '["a.a","b.b"]' "$(jq -c .recommendations .vscode/extensions.json)" "recommendations"
}

test_unknown_editor_exits_2() {
  apply emacs
  assert_eq 2 "$STATUS" "exit status"
  assert_contains "$STDERR" "Unknown editor: emacs" "stderr"
}

run_tests
