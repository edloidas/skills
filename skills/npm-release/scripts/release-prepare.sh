#!/bin/bash

# Release Preparation Script
# Validates git status and runs pre-release checks
# Optimized for agent interpretation

set -e  # Exit on error

# Check if we're in a git repository
if ! git rev-parse --git-dir > /dev/null 2>&1; then
  echo "ERROR: Not a git repository"
  exit 1
fi

# Check for package.json
if [ ! -f "package.json" ]; then
  echo "ERROR: No package.json found in $(pwd)"
  echo "This script must be run from a pnpm/bun/npm project root"
  exit 1
fi

# The release branch is the repo's default branch, or one the user named with
# --branch. Anything else is refused.
RELEASE_BRANCH=""
if [[ "$1" == "--branch" ]]; then
  RELEASE_BRANCH="$2"
  if [[ -z "$RELEASE_BRANCH" ]]; then
    echo "ERROR: --branch needs a branch name"
    exit 1
  fi
fi

CURRENT_BRANCH=$(git branch --show-current)

# The remote release-execute.sh pushes to: the branch's upstream, else origin.
REMOTE=""
if [[ -n "$CURRENT_BRANCH" ]]; then
  REMOTE=$(git config --get "branch.$CURRENT_BRANCH.remote" 2>/dev/null || true)
fi
if [[ -z "$REMOTE" ]] || [[ "$REMOTE" == "." ]]; then
  REMOTE="origin"
fi

DEFAULT_BRANCH=$(git symbolic-ref --quiet --short "refs/remotes/$REMOTE/HEAD" 2>/dev/null | sed "s|^$REMOTE/||" || true)
if [[ -z "$DEFAULT_BRANCH" ]] && command -v gh &> /dev/null; then
  DEFAULT_BRANCH=$(gh repo view --json defaultBranchRef -q .defaultBranchRef.name 2>/dev/null || true)
fi

echo "Branch: $CURRENT_BRANCH"
echo "Default branch: ${DEFAULT_BRANCH:-unknown}"

if [[ -z "$CURRENT_BRANCH" ]]; then
  echo "ERROR: Detached HEAD; check out the release branch first"
  exit 1
fi

if [[ -n "$RELEASE_BRANCH" ]]; then
  if [[ "$CURRENT_BRANCH" != "$RELEASE_BRANCH" ]]; then
    echo "ERROR: On $CURRENT_BRANCH, but the named release branch is $RELEASE_BRANCH"
    exit 1
  fi
elif [[ -z "$DEFAULT_BRANCH" ]]; then
  echo "ERROR: Could not detect the default branch (no $REMOTE/HEAD, no gh)"
  echo "       Run 'git remote set-head $REMOTE --auto', or pass --branch <name>"
  exit 1
elif [[ "$CURRENT_BRANCH" != "$DEFAULT_BRANCH" ]]; then
  echo "ERROR: On $CURRENT_BRANCH, not the default branch $DEFAULT_BRANCH"
  echo "       Releasing from another branch needs --branch $CURRENT_BRANCH, named by the user"
  exit 1
fi

# Check for uncommitted changes
if [[ -n $(git status --porcelain) ]]; then
  echo "ERROR: Uncommitted changes detected"
  git status --short
  exit 1
fi

# Detect package manager
# Lockfile-driven detection. If a lockfile is present, the repo has opted into
# that manager — honor it and error if the tool is missing. Without a lockfile,
# fall back to availability in preference order: pnpm > bun > npm.
if [ -f "pnpm-lock.yaml" ]; then
  if ! command -v pnpm &> /dev/null; then
    echo "ERROR: pnpm-lock.yaml found but pnpm not installed"
    exit 1
  fi
  PKG_MANAGER="pnpm"
elif [ -f "bun.lock" ] || [ -f "bun.lockb" ]; then
  if ! command -v bun &> /dev/null; then
    echo "ERROR: bun.lock found but bun not installed"
    exit 1
  fi
  PKG_MANAGER="bun"
elif [ -f "package-lock.json" ]; then
  if ! command -v npm &> /dev/null; then
    echo "ERROR: package-lock.json found but npm not installed"
    exit 1
  fi
  PKG_MANAGER="npm"
elif command -v pnpm &> /dev/null; then
  PKG_MANAGER="pnpm"
elif command -v bun &> /dev/null; then
  PKG_MANAGER="bun"
elif command -v npm &> /dev/null; then
  PKG_MANAGER="npm"
else
  echo "ERROR: No supported package manager found (pnpm, bun, npm)"
  exit 1
fi

echo "Package manager: $PKG_MANAGER"

# Run the dry run
# A project's own `release:dry` script wins; without one, the package is built
# and packed the way a publish would. `publish --dry-run` is not used: it judges
# the version not bumped yet, which npm 11 refuses once it is on the registry,
# it runs the publish and postpublish hooks for real, and bun's needs a login.
has_script() {
  if command -v jq &> /dev/null; then
    jq -e --arg name "$1" '.scripts[$name] // empty' package.json > /dev/null 2>&1
  else
    grep -q "\"$1\"[[:space:]]*:" package.json
  fi
}

is_private() {
  if command -v jq &> /dev/null; then
    jq -e '.private == true' package.json > /dev/null 2>&1
  else
    grep -Eq '"private"[[:space:]]*:[[:space:]]*true' package.json
  fi
}

run_step() {
  echo "Running dry-run release: $*"
  if ! "$@"; then
    echo "ERROR: Release dry-run failed: $*"
    exit 1
  fi
}

if has_script "release:dry"; then
  case "$PKG_MANAGER" in
    pnpm) run_step pnpm release:dry ;;
    bun) run_step bun run release:dry ;;
    npm) run_step npm run release:dry ;;
  esac
else
  if is_private; then
    echo "WARNING: package.json is marked private; the registry publish will be refused"
  fi

  # Packing runs prepack, prepare, and postpack, but not prepublishOnly.
  if has_script "prepublishOnly"; then
    case "$PKG_MANAGER" in
      # `pnpm run` would otherwise install missing dependencies into the tree.
      pnpm) run_step pnpm --config.verify-deps-before-run=false run prepublishOnly ;;
      bun) run_step bun run prepublishOnly ;;
      npm) run_step npm run prepublishOnly ;;
    esac
  fi

  case "$PKG_MANAGER" in
    pnpm)
      # `pnpm pack --dry-run` fails on pnpm 10.12 and older, and skips postpack.
      PACK_DIR=$(mktemp -d "${TMPDIR:-/tmp}/release-pack.XXXXXX")
      trap 'rm -rf "$PACK_DIR"' EXIT
      run_step pnpm pack --pack-destination "$PACK_DIR"
      ;;
    bun) run_step bun pm pack --dry-run ;;
    npm) run_step npm pack --dry-run ;;
  esac
fi

echo "SUCCESS: All pre-flight checks passed"
