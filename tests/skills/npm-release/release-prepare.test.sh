#!/usr/bin/env bash
# release-prepare.sh — the gate in front of a publish. Every one of its checks
# exists to stop a release, so the cases that matter are the refusals: a wrong
# branch, a dirty tree, a lockfile whose package manager is not installed.

. "$(dirname "$0")/../../lib/assert.sh"
. "$(dirname "$0")/../../lib/fixture.sh"

PREPARE="skills/npm-release/scripts/release-prepare.sh"

prepare() {
  run bash "$(script "$PREPARE")"
}

# A clean package repo on `main`, with PATH isolated so no real package manager
# or `gh` leaks in, and an origin whose HEAD names the branch as the default.
pkg_repo() {
  local branch="${1:-main}"
  stub_path > /dev/null
  init_repo repo "$branch"
  cd repo
  printf '{"name":"demo","version":"1.2.3"}\n' > package.json
  commit "initial" package.json '{"name":"demo","version":"1.2.3"}'
  # `commit` appends, so rewrite the file it just committed.
  printf '{"name":"demo","version":"1.2.3"}\n' > package.json
  git add package.json
  git commit --quiet --amend --no-edit
  add_remote "$branch"
}

# A package manager that reports the dry-run outcome the case wants.
stub_pm() {
  local name="$1" code="${2:-0}"
  stub "$name" <<EOF
printf 'dry-run invoked: %s\\n' "\$*"
exit $code
EOF
}

# --------------------------------------------------------------- preconditions --

test_outside_a_git_repository_exits_1() {
  mkdir -p empty
  cd empty
  printf '{"name":"demo","version":"1.0.0"}\n' > package.json
  prepare
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Not a git repository" "output"
}

test_missing_package_json_exits_1() {
  stub_path > /dev/null
  init_repo repo main
  cd repo
  commit "initial"
  prepare
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "No package.json found" "output"
}

test_wrong_branch_exits_1() {
  pkg_repo main
  git checkout --quiet -b feature
  stub_pm pnpm 0
  prepare
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "On feature, not the default branch main" "output"
  assert_not_contains "$STDOUT" "dry-run invoked" "output"
}

test_master_is_accepted() {
  pkg_repo master
  stub_pm pnpm 0
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Branch: master" "output"
}

# The default branch is whatever origin says, not a hardcoded master/main.
test_a_develop_default_branch_is_accepted() {
  pkg_repo develop
  stub_pm pnpm 0
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Default branch: develop" "output"
  assert_contains "$STDOUT" "dry-run invoked" "output"
}

# With a non-standard default, main is just another branch.
test_main_is_refused_when_the_default_is_develop() {
  pkg_repo develop
  git checkout --quiet -b main
  stub_pm pnpm 0
  prepare
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "On main, not the default branch develop" "output"
  assert_not_contains "$STDOUT" "dry-run invoked" "output"
}

test_gh_supplies_the_default_branch_when_origin_head_is_unset() {
  pkg_repo develop
  git symbolic-ref --delete refs/remotes/origin/HEAD
  stub_gh_default_branch develop
  stub_pm pnpm 0
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Default branch: develop" "output"
}

test_undetectable_default_branch_exits_1() {
  pkg_repo main
  git symbolic-ref --delete refs/remotes/origin/HEAD
  stub_pm pnpm 0
  prepare
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Could not detect the default branch" "output"
  assert_not_contains "$STDOUT" "dry-run invoked" "output"
}

test_a_named_release_branch_is_accepted() {
  pkg_repo main
  git checkout --quiet -b release-2.x
  stub_pm pnpm 0
  run bash "$(script "$PREPARE")" --branch release-2.x
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "dry-run invoked" "output"
}

test_a_random_branch_is_refused_even_with_a_named_release_branch() {
  pkg_repo main
  git checkout --quiet -b scratch
  stub_pm pnpm 0
  run bash "$(script "$PREPARE")" --branch release-2.x
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "On scratch, but the named release branch is release-2.x" "output"
  assert_not_contains "$STDOUT" "dry-run invoked" "output"
}

# Detached HEAD has no branch name, so the branch check must refuse rather than
# treat an empty name as acceptable.
test_detached_head_exits_1() {
  pkg_repo main
  commit "second"
  git checkout --quiet HEAD~1
  stub_pm pnpm 0
  prepare
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Detached HEAD" "output"
}

test_uncommitted_changes_exit_1() {
  pkg_repo main
  printf 'dirty\n' >> file.txt
  stub_pm pnpm 0
  prepare
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Uncommitted changes detected" "output"
  assert_not_contains "$STDOUT" "dry-run invoked" "output"
}

# An untracked file is a change too — releasing with one is releasing something
# that is not in the tag.
test_untracked_files_exit_1() {
  pkg_repo main
  printf 'new\n' > untracked.txt
  stub_pm pnpm 0
  prepare
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Uncommitted changes detected" "output"
}

# --------------------------------------------------- package manager detection --
# A lockfile means the repo has opted into that manager. Honoring it and failing
# loudly when the tool is missing is the point — silently falling through to a
# different manager would resolve a different dependency tree.

test_pnpm_lockfile_selects_pnpm() {
  pkg_repo main
  : > pnpm-lock.yaml
  git add pnpm-lock.yaml && git commit --quiet -m "lockfile"
  stub_pm pnpm 0
  stub_pm npm 0
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Package manager: pnpm" "output"
  assert_contains "$STDOUT" "dry-run invoked: pack --pack-destination" "output"
}

test_pnpm_lockfile_without_pnpm_exits_1() {
  pkg_repo main
  : > pnpm-lock.yaml
  git add pnpm-lock.yaml && git commit --quiet -m "lockfile"
  stub_pm npm 0
  prepare
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "pnpm-lock.yaml found but pnpm not installed" "output"
  assert_not_contains "$STDOUT" "dry-run invoked" "output"
}

test_bun_lockfile_selects_bun() {
  pkg_repo main
  : > bun.lock
  git add bun.lock && git commit --quiet -m "lockfile"
  stub_pm bun 0
  stub_pm npm 0
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Package manager: bun" "output"
  assert_contains "$STDOUT" "dry-run invoked: pm pack --dry-run" "output"
}

test_binary_bun_lockfile_selects_bun() {
  pkg_repo main
  : > bun.lockb
  git add bun.lockb && git commit --quiet -m "lockfile"
  stub_pm bun 0
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Package manager: bun" "output"
}

test_npm_lockfile_selects_npm() {
  pkg_repo main
  : > package-lock.json
  git add package-lock.json && git commit --quiet -m "lockfile"
  stub_pm npm 0
  stub_pm pnpm 0
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Package manager: npm" "output"
  assert_contains "$STDOUT" "dry-run invoked: pack --dry-run" "output"
}

# Without a lockfile there is nothing to honor, so availability decides in
# preference order: pnpm, then bun, then npm.
test_no_lockfile_prefers_pnpm() {
  pkg_repo main
  stub_pm pnpm 0
  stub_pm bun 0
  stub_pm npm 0
  prepare
  assert_contains "$STDOUT" "Package manager: pnpm" "output"
}

test_no_lockfile_falls_back_to_bun_then_npm() {
  pkg_repo main
  stub_pm bun 0
  stub_pm npm 0
  prepare
  assert_contains "$STDOUT" "Package manager: bun" "output"
}

test_no_lockfile_and_only_npm_selects_npm() {
  pkg_repo main
  stub_pm npm 0
  prepare
  assert_contains "$STDOUT" "Package manager: npm" "output"
}

test_no_package_manager_at_all_exits_1() {
  pkg_repo main
  prepare
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "No supported package manager found" "output"
}

# -------------------------------------------------------------------- dry run --

# A project's own release:dry script is preferred over packing.
with_release_dry() {
  printf '{"name":"demo","version":"1.2.3","scripts":{"release:dry":"true"}}\n' > package.json
  git add package.json && git commit --quiet -m "release:dry"
}

test_pnpm_runs_the_project_release_dry_script_when_present() {
  pkg_repo main
  with_release_dry
  stub_pm pnpm 0
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "dry-run invoked: release:dry" "output"
}

test_bun_runs_the_project_release_dry_script_when_present() {
  pkg_repo main
  with_release_dry
  : > bun.lock
  git add bun.lock && git commit --quiet -m "lockfile"
  stub_pm bun 0
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "dry-run invoked: run release:dry" "output"
}

test_npm_runs_the_project_release_dry_script_when_present() {
  pkg_repo main
  with_release_dry
  stub_pm npm 0
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "dry-run invoked: run release:dry" "output"
}

# Without release:dry, pnpm falls back to packing instead of failing on a
# missing script.
test_pnpm_without_release_dry_packs() {
  pkg_repo main
  stub_pm pnpm 0
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "dry-run invoked: pack --pack-destination" "output"
}

# A manager as it behaves between releases: package.json still carries the
# version already on the registry, so npm 11 refuses `publish`, dry run or not.
stub_pm_with_published_version() {
  stub "$1" <<'EOF'
printf 'dry-run invoked: %s\n' "$*"
case " $* " in
  *" publish "*) echo "You cannot publish over the previously published versions: 1.2.3."; exit 1 ;;
esac
exit 0
EOF
}

test_an_already_published_current_version_passes() {
  pkg_repo main
  stub_pm_with_published_version npm
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "SUCCESS: All pre-flight checks passed" "output"
}

with_prepublish_only() {
  printf '{"name":"demo","version":"1.2.3","scripts":{"prepublishOnly":"true","postpublish":"true"}}\n' > package.json
  git add package.json && git commit --quiet -m "prepublishOnly"
}

test_prepublish_only_runs_before_packing_for_every_manager() {
  local pm
  pkg_repo main
  with_prepublish_only
  for pm in npm bun pnpm; do
    stub_pm "$pm" 0
    prepare
    assert_eq 0 "$STATUS" "$pm exit status"
    assert_contains "$STDOUT" "run prepublishOnly" "$pm output"
    assert_contains "${STDOUT#*run prepublishOnly}" "pack" "$pm output after prepublishOnly"
    assert_not_contains "$STDOUT" "postpublish" "$pm output"
    unstub "$pm"
  done
}

test_failing_prepublish_only_exits_1_without_packing() {
  pkg_repo main
  with_prepublish_only
  stub_pm npm 1
  prepare
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Release dry-run failed: npm run prepublishOnly" "output"
  assert_not_contains "$STDOUT" "npm pack" "output"
}

test_a_private_package_is_reported() {
  pkg_repo main
  printf '{"name":"demo","version":"1.2.3","private":true}\n' > package.json
  git add package.json && git commit --quiet -m "private"
  stub_pm bun 0
  prepare
  assert_contains "$STDOUT" "WARNING: package.json is marked private" "output"
}

test_the_run_leaves_the_tree_and_tmpdir_clean() {
  pkg_repo main
  stub pnpm <<'EOF'
while [ $# -gt 0 ]; do
  if [ "$1" = "--pack-destination" ]; then echo tarball > "$2/demo-1.2.3.tgz"; echo "packed into $2"; fi
  shift
done
EOF
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "packed into $TMPDIR/release-pack." "output"
  assert_eq "" "$(git status --porcelain)" "work tree"
  assert_eq "" "$(find "$TMPDIR" -maxdepth 1 -name 'release-pack.*')" "leftover pack directory"
}

test_failing_dry_run_exits_1() {
  pkg_repo main
  : > pnpm-lock.yaml
  git add pnpm-lock.yaml && git commit --quiet -m "lockfile"
  stub_pm pnpm 1
  prepare
  assert_eq 1 "$STATUS" "exit status"
  assert_contains "$STDOUT" "Release dry-run failed" "output"
  assert_not_contains "$STDOUT" "All pre-flight checks passed" "output"
}

test_passing_dry_run_reports_success() {
  pkg_repo main
  : > pnpm-lock.yaml
  git add pnpm-lock.yaml && git commit --quiet -m "lockfile"
  stub_pm pnpm 0
  prepare
  assert_eq 0 "$STATUS" "exit status"
  assert_contains "$STDOUT" "SUCCESS: All pre-flight checks passed" "output"
}

run_tests
