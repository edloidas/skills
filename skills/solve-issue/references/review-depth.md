# Review Depth

How much review a change gets, and what sends it round again. Phases 4.4 and 4.6 read the depth from
here; nothing else sets it. In slice mode, size each slice on its own.

## Light or full

Size the working-tree diff against the fork once, at the start of Phase 4.4. It is **light** when
every line below holds, and **full** otherwise. One that you cannot settle from the diff does not
hold.

- At most 50 changed lines, lockfiles and generated output not counted.
- No behaviour change: nothing a user, a caller, or a test could observe differs.
- No public contract touched: an export, an API, a schema, a config key or default, a CLI flag, a
  file format, a published type.
- No security surface touched: authentication, permissions, input handling, secrets, dependencies,
  CI workflows.
- No stored data touched: a migration, a write or delete path, a serialization format.

Size alone never makes a diff light: a one-line change to a condition is full.

| Depth | Phase 4.4 simplifier | Phase 4.6 review |
| ----- | -------------------- | ---------------- |
| Light | Not dispatched | `changes-review --base <fork> --mode simple`, told to run its cold reviewer alone. It still verifies each finding |
| Full | Dispatched | `changes-review --base <fork> --issue <N>`, with no flag that drops a reviewer: its default mode adds one from another model family when such a CLI is available, and its report says when none ran |

## The user's decisions

On a full review, pass `changes-review` what the user decided about this issue, as **the user's
decisions**: an answer at a gate, a correction in the session, a design they approved, or the
decisions a coordinator passed on as theirs. Quote their words. A decision outranks the issue text,
so without it the intent reviewer reports the user's own choice as a gap.

A choice this run made — a `Decided unattended` line, a plan nobody approved — is the implementer's
reasoning and is not passed. A light review takes neither: its one reviewer is blind to the request.

## Round 2

Run a second round when a round-1 fix changed behaviour: anything the no-behaviour-change line above
would fail. Freeze again, then review only the fix: `--mode simple`, with the round-1 snapshot as
`--base`, and the issue and the user's decisions as in a full review. A fix that only touched
comments, names, formatting, or tests does not trigger it.

Rejected findings do not trigger it either: the diff is the same, so a second round reads what the
first one read. What guards a wrong rejection is the bar for a Reject, its verbatim row in the
summary, and `doubt` under `auto`.

If round 2 surfaces another large batch, do not run a third: apply the clear fixes and list the rest
as Notes.
