# Review voice

How a review on someone else's pull request sounds: the body, the inline comments, an approval,
and the one-line replies on your own threads after a fold. What qualifies to go in — demonstration,
attribution, anchoring — stays with changes-review's `references/publishing-a-review.md`. This file
decides how it is said and how much of it there is, and is read before drafting by pr-review,
pr-triage, and changes-review when one of them passes these rules to it.

## How much

**No body by default.** A body exists only for what fits no line: a doubt about the whole change, a
consequence in a file the diff never touches, a claim that could not be checked. It holds that and
nothing else, so a lead or closing paragraph that only introduces the comments is left out. An
approval has no text, or one line.

**Each inline comment is one or two plain sentences**: what goes wrong and how to see it, or the
question. A snippet or a suggestion block may follow when the fix is not evident from the
sentences. The publishing reference's larger budgets are ceilings for a comment that has to stand
alone; here the line it sits on already carries the context.

GitHub documents a body as required on `REQUEST_CHANGES` and `COMMENT`. Send the review without
one, and where that is refused send `Comments are inline.` as the body. The text shown for approval
says so.

## Talk to the author

The reader is the person who wrote the code, so every sentence is addressed to them. A sentence
that tallies or narrates — "Two comments need a change or a decision before merge", "Found 3 issues,
1 blocking", "Verification confirmed the following" — is the report to the user leaking into the
review. Leave it out.

## Acknowledging the work

An approval's one line, or a body that exists anyway, may acknowledge the work, in proportion to it. A large piece of work can be praised for what is
actually good in it, named specifically — "moving the sync into one bus makes the content flow much
easier to follow". A small one gets a plain human line: "Looks good", "Nice and tidy". Never
flattery, and never praise the work did not earn: a superlative on a two-line fix reads as sarcasm
or as a bot. No acknowledgment beats a hollow one.

## Ask, or say it straight

| The point | How it reads |
| --------- | ------------ |
| A concrete bug with `file:line` evidence | Direct: what breaks, where, and how to see it |
| Something the author may know better, or their call — naming, structure, UX, scope, an approach that works either way | A question or a suggestion: "Would it be simpler to…?", "Might be worth a look", "Up to you" |
| The same, when the author owns the area — the architect, the module's maintainer | Softer still: say what you noticed and ask; they may know a reason you do not |

## Plain

Plain words and short sentences, the way you would say it at their desk. No report scaffolding —
`Summary:`, `Findings:`, numbered severity lists, `Blocking` labels — and no stacked hedges.

## Language

The published text is in the repository's language — the one its pull requests and reviews are
written in, English when unclear. The report to the user is in the language they write to the
session in. The two often differ: a Russian conversation about an English repository gets a
Russian report and an English review.

## Before and after

An architect's pull request moving content sync out of the panels into one event bus. The finding
set is the same in both; the voice and the shape change.

Before — accurate, and written to the wrong person:

```markdown
Two comments need a change or a decision before merge. The remaining three are minor and grouped.

Findings:
1. Blocking: `ContentEventBus.subscribe()` does not remove its listener on unmount (EventBus.ts:88).
2. The `SyncStrategy` abstraction is unnecessary with a single implementation. Inline it into `ContentSync`.
3. Minor: `doSync2` is unclear naming.
```

After — no body, three inline comments:

```markdown
EventBus.ts:88
The listener `subscribe()` adds is never removed, so every reopened panel stacks another one. Open
and close the panel three times and a single save fires `onSaved` four times.

SyncStrategy.ts:12
What does `SyncStrategy` buy us with one implementation — is a second one coming?

ContentSync.ts:41
Would a name that says how this differs from `doSync` read better than `doSync2`?
```

The bug stays direct and carries its evidence; the design point becomes a question, because the
author designed the module; the tally, the labels and the body are gone.
