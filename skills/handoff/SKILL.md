---
name: handoff
description: >
  Compact the current conversation into a handoff a fresh agent can pick up cold; with `doc`,
  writes it to a per-project file and prints only its path.
when_to_use: >
  "hand off", "write a handoff", "summarize the session", "prepare context for the next
  session", "handoff doc". Also when a session is ending with work unfinished.
license: MIT
compatibility: Claude Code, Codex, OpenCode, Pi
argument-hint: "[doc] [focus...]"
allowed-tools: Read Write Bash Glob Grep
metadata:
  author: edloidas
  tier: auto
---

# Handoff — Pass The Baton

Summarize the current in-context conversation into a handoff a fresh agent (or
future-you) can pick up without re-reading the session. Two output modes:

- **Inline mode** (default) — render the handoff as Markdown directly in chat.
  Nothing else. The output is the handoff.
- **Doc mode** — write the handoff to a per-project file and print only two
  lines in chat: a link to the file and a copy-paste shortcut for the next
  session.

Inline mode writes nothing. Doc mode writes exactly one Markdown file, in the host's
projects directory (or `.tmp/handoff/` when the host is unknown). Neither mode edits
the project, stages, or commits.

## Hard Rules

1. **No preamble.** Do not say "Here's the handoff" or summarize what you're
   about to write. The output is the handoff itself.
2. **No duplication.** If a fact is captured in a committed file, plan, PRD,
   issue, PR, or diff, link or path-reference it. Do not restate it.
3. **No fabrication.** Every fact in the handoff comes from the in-context
   conversation, files you read this session, or tool output you observed.
   Don't invent decisions, file paths, or commit messages. Provenance is the
   easiest thing to fake and the hardest to catch: a commit hash, a date, a
   version, or a "this broke in" claim appears only if a command returned it in
   this session. No result means the claim is dropped, not softened into
   "has likely been broken for a while".
4. **Redact secrets.** Never include API keys, tokens, passwords, PII, or
   credentials visible in the conversation. If a secret is load-bearing
   context, reference where it lives (env var name, 1Password item, secret
   manager path) instead of pasting it.
5. **Empty sections never render.** Pick from the section pool only what
   applies. If only Goal and Next step exist, that's the whole handoff.

## Argument parsing

The skill accepts a free-form argument string (`$ARGUMENTS`). Parse it once:

1. **Mode keyword.** If the tokens contain any of `doc`, `document`, or
   `--doc` (case-insensitive, as a standalone token), switch to doc mode and
   remove that token. Otherwise inline mode.
2. **Focus.** The remaining tokens, joined with spaces, become the **focus**
   string. The focus slants what the handoff emphasizes and seeds the
   filename slug. Empty focus is fine — the handoff still works.

Examples:

| Invocation                         | Mode   | Focus                |
| ---------------------------------- | ------ | -------------------- |
| `/handoff`                         | inline | _(none)_             |
| `/handoff doc fix login bug`       | doc    | `fix login bug`      |
| `/handoff fix the login bug --doc` | doc    | `fix the login bug`  |

## Section pool

Pick from this pool. Include a section only if you actually have content for
it from the conversation. Order them as listed.

**Core (almost always present)**

- **Goal** — what the user wants, in one or two sentences. Top-level intent.
- **Where we are** — project path, branch, working-tree state (clean / dirty /
  staged), last commit hash + subject. One short paragraph or a tight list.
  When the session touched more than one thread — branches, PRs, issues — list
  one line per thread, led by its state tag: `[merged #N]`, `[open PR #N]`,
  `[in flight <branch>]`, `[verified, uncommitted]`, `[reverted #N]`,
  `[planned, not started]`. One thread keeps the prose.

  ```markdown
  ## Where we are
  `~/repo/acme-api`, on `issue-217`, tree dirty.
  - `[merged #214]` tenant-keyed profile cache
  - `[open PR #216]` cache metrics, waiting on review
  - `[verified, uncommitted]` `issue-217` eviction fix, tests green
  - `[planned, not started]` drop the legacy `v1` cache reader
  ```
- **What's been decided** — design choices, assumptions adopted, scope cuts.
  Prevents the next session from re-litigating settled questions.
- **Next step** — the specific concrete action the next session should take
  first. What "progress" means from here.

**Conditional (only when applicable)**

- **Problem & repro** — bug sessions: failure, reproduction steps, expected
  vs actual.
- **Findings** — discoveries from this session that aren't yet captured in
  code or commits.
- **Tried & ruled out** — paths explored and dropped, with the reason. Stops
  the next agent re-walking dead ends.
- **Open questions** — gaps the previous session didn't close.
- **Gotchas** — non-obvious constraints learned the hard way.
- **References** — paths and URLs to issues, PRs, plans, ADRs, diffs.
  Pointers, not copies — except a file in a temp or scratchpad directory, which
  may be gone by the next session: put what it holds in the handoff itself.
- **Suggested skills** — by name (e.g. `live-probe`,
  `resolve-conflicts`). One short line each — what the next agent might
  reach for, why.

**Not sections:** "Impact" folds into Goal; "Changes made" is `git log` — cite
the commits under Where we are; a narrative "Summary of what we did" is noise.

## Inline mode

Render the handoff directly as Markdown in chat. No code-fence wrapper.

Start with:

```
# Handoff

<project-name> · <branch> · <YYYY-MM-DD HH:MM>
```

Then the applicable sections, each as `## Section name` followed by its
content. Do not print a trailing summary, sign-off, or question.

### A complete inline handoff

```markdown
# Handoff

acme-api · issue-214 · 2026-09-02 17:40

## Goal
Stop the profile cache serving one tenant's body to another, without losing the
p95 win the cache was added for.

## Where we are
`~/repo/acme-api`, branch `issue-214`, tree dirty (3 modified, nothing staged).
Last commit `a91c4e2 fix: key the profile cache by tenant #214`.

## What's been decided
Key on `tenant + URL` rather than dropping the cache — measured at
`bench/parse.ts`, a correct per-tenant cache still saves ~12ms of the 40ms parse.

## Tried & ruled out
Keying on the resolved `Host` header: `resolveTenant()` runs after routing
(`src/router.ts:88`), so the header is not yet normalised at cache-write time.

## Next step
Add the seeded two-tenant case to `test/cache.test.ts` — it currently passes
against the buggy key, which is why the bug shipped.

## References
- Issue: https://github.com/acme/api/issues/214
```

## Doc mode

1. Resolve the encoded cwd: take the absolute working directory and replace
   every character that is not a letter or a digit with `-`. Example:
   `/Users/foo/.config/proj` → `-Users-foo--config-proj`.
2. Build the filename: `YYYY-MM-DD-HHMM[-slug].md`, local time. Slug is
   derived from the focus string if present:
   - Lowercase, replace non-alphanumeric runs with `-`, trim leading/trailing
     `-`, collapse repeats, cap at ~40 chars. Use the first 4–6 meaningful
     words.
   - Omit the slug entirely if focus is empty.
3. Target path — use the first directory that matches the host you are running in:

   | Host | Base directory |
   | ---- | -------------- |
   | Claude Code | `~/.claude/projects/<encoded-cwd>/handoff/` |
   | Codex | `~/.codex/projects/<encoded-cwd>/handoff/` |
   | OpenCode | `${XDG_CONFIG_HOME:-~/.config}/opencode/projects/<encoded-cwd>/handoff/` |
   | pi | `~/.pi/agent/projects/<encoded-cwd>/handoff/` |
   | Unknown, or you cannot tell | `.tmp/handoff/` in the current project — take this over guessing a home directory |

4. Create the `handoff/` directory if needed.
5. On collision (same filename), suffix with `-2`, `-3`, … before `.md`.
6. Write the same Markdown body as inline mode to the file.
7. Print to chat exactly two lines, nothing else:

   ```
   [<filename>](<absolute-path>)
   Read @<absolute-path> and continue the work.
   ```

   The first line renders as a clickable link in hosts that support it; the second is
   the copy-paste shortcut for starting the next session.

## Gathering data

Use only what the in-context conversation already provides plus light,
read-only inspection if needed:

- `git rev-parse --abbrev-ref HEAD` — current branch.
- `git status --short` — working-tree state.
- `git log -1 --oneline` — last commit.
- `basename "$PWD"` — project name for the strap line.

Read-only commands only. Reading project files to ground a fact is fine, but
only if the conversation pointed at them — don't go exploring.

## Edge cases

- **Empty session / nothing substantive happened** — exit with one line:
  > **Nothing worth handing off from this session.**
  No file, no Markdown body.
- **Compacted session** — early turns may be invisible. Note this once under
  Goal or in a one-line aside if it materially affects the handoff.
- **Focus argument unrelated to actual session work** — trust the focus as
  the user's framing for the next session, even if the previous session
  drifted. Slant the handoff toward continuing in the focus direction.
- **Multiple intermixed threads in the session** — every thread gets its line
  under Where we are. The other sections follow one: the thread the focus
  points at, or with no focus, the one the user spent the most recent turns on.
