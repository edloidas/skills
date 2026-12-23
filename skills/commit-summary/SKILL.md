---
name: commit-summary
description: >
  Write a commit message body derived from the code behind the change, not from a summary of the
  diff.
license: MIT
compatibility: Claude Code, Codex, OpenCode, Pi
allowed-tools: Read Grep Bash(git status:*) Bash(git ls-files:*) Bash(git diff:*) Bash(git log:*) Bash(git show:*) Bash(git blame:*)
argument-hint: "['staged only', 'since <commit>', commit, range, instructions, or empty]"
metadata:
  tier: routed
---

# Commit body writer

Produce the part of a commit message that is **not recoverable from the diff**.
Whoever reads the commit later already has the diff; what they do not have is what
the running code does that forced the change, which call reaches the broken path,
what breaks for someone who updates, when the defect was introduced, and what was
noticed and deliberately left alone.

Output the body text only — no subject line, no preamble, no commentary. The caller
owns the subject.

## Arguments

| Argument | Behavior |
| --- | --- |
| (empty) | Analyze staged, unstaged, and untracked changes |
| `staged only` | Analyze the index only |
| `since <commit>` | Analyze everything after that commit as one change: the commits since, plus staged, unstaged, and untracked changes |
| a commit ref | Analyze that commit |
| a range, `<a>..<b>` | Analyze the commits in it, and nothing uncommitted |
| any of these, then `-- <files>` | Analyze only those files: the caller commits nothing else, so leave the rest out of the body |
| anything else | Treat as additional instructions or context |

## Step 1: See the change

```bash
git status --short
git diff; git diff --cached                # (empty); staged only: the second alone
git diff <commit>                          # since <commit>: committed, staged and unstaged together
git show <ref>; git diff <a>...<b>         # a commit ref; a range, from where b left a
git ls-files --others --exclude-standard   # (empty) and since: no diff shows these, so read them
```

With a file list, append `-- <files>` to each command.

Read the actual hunks, not just the stat. You need the semantics of the edit to
weigh it. Under `since`, a `wip:` subject says nothing about the change, and history that dates a
defect is searched from `<commit>` back, not from `HEAD`.

## Step 2: Weigh the change

**Derive** (Step 3) when the change alters behaviour, a contract, a public type, or
a default, or when it fixes a defect.

**Report** (Step 4) when the change is mechanical (a rename, a mass import rewrite,
a formatting pass), generated (lockfiles, build output, snapshots, regenerated
trees), or purely additive scaffolding with no behaviour to describe.

Weight decides, not diff size. A one-line semantic fix derives. A rename across 30
files is one fact and reports.

A mixed change is weighed on its heaviest part: derive for the behaviour change,
and give the mechanical remainder one line.

## Step 3: Derive

Read `references/commit-body.md` and follow it. It carries the seven questions, the
table of which code is authoritative for each kind of change, the evidence rules,
the writing rules, and three worked bodies.

Four things from it that decide whether the output is worth its cost:

- **Answer against the code**, not the diff. Open the implementation behind the
  declaration, the client behind the handler, the changelog behind the bump.
- **Skip any question with no real answer.** Three honest paragraphs beat seven
  padded ones. Padding is the failure mode of this skill.
- **Never invent provenance.** A hash appears only if a command returned it in this
  session; an enumerated call path is traced in the source or reproduced. No result
  means the paragraph is dropped, not softened.
- **Plain words, short sentences**, in the register of the `explain` skill: trace the
  mechanism on real symbols instead of characterising it. Each paragraph opens on a
  past-tense verb, and the sentence after it is the reason, stated as behaviour.

When the caller hands over design rationale pulled out of source comments — a
cleanup pass reporting "Suggested for commit message" — that text answers *why the
code is built this way*. Fold it into the first paragraph. Do not append it as a
block at the end.

Output paragraphs, blank-line separated, wrapped at 80. A change with three facts gets
three, not seven:

```
`stableTypeOrdering` was added for TypeScript 6, where it defaulted to `false`.
TypeScript 7 enables it by default.

`moduleResolution: NodeNext` is implied by `module: NodeNext`, and `esModuleInterop`
defaults to `true` in TypeScript 7.

Kept `strict` explicit so the project adopts any stricter checks added under this
option in future TypeScript versions.
```

## Step 4: Report

For mechanical and generated changes, one sentence per line, two or three lines,
past tense, no blank lines, no bullets:

```
Renamed `useToggle` to `useToggleGroup` across 31 call sites.
Regenerated the Codex wrapper symlink trees.
```

Name what a reader cannot see from the file list — the count, the mechanism, the
tool that generated it. Do not invent a rationale paragraph for a change that has
none.

## Repo conventions win

Check the project's `CLAUDE.md`, `AGENTS.md`, or `CONTRIBUTING.md` for commit
conventions. A house style that caps body width, forbids paragraphs, prescribes a
template, or requires another language overrides both formats above. Answer as many
questions as it has room for, in order, and drop the rest.

## Footer

Add only when it applies, after a blank line:

- `Fixes #123` / `Resolves #456`
- `BREAKING CHANGE: <what changed>`
- `Co-authored-by: <a human's name> <email>`

## No attribution

The body ends on its last paragraph: no AI, session-link, or assistant co-author footer, and
none copied forward. Callers strip any that slip through at commit time.

## Out of scope

Subject lines — the reference examples show one only for context; the caller writes it. Running
`git commit`, and splitting a change into several commits — Question 7 shows the seam,
the caller decides. Release notes, like PR bodies, are a different contract.
