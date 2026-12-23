# Review voice

How a review on someone else's pull request sounds: the body, the inline comments, an approval,
and the one-line replies on your own threads after a fold. Thread replies take **Sound like a
person** and **Plain** from here too. What qualifies to go in — demonstration, attribution,
anchoring — stays with changes-review's `references/publishing-a-review.md`. This file
decides how it is said and how much of it there is, and is read before drafting by pr-review,
pr-triage, and changes-review when one of them passes these rules to it.

## How much

**No body by default.** A body exists only for what fits no line: a take on the whole change with
its reasons, a consequence in a file the diff never touches, a claim that could not be checked. It
holds that and nothing else, so a lead or closing paragraph that only introduces the comments is left
out. An approval has no text, or one line.

**Each inline comment is one or two plain sentences**: what a user or caller would see go wrong,
then the question or the fix. Internals come in only when the point is unclear without them. A snippet
or a suggestion block may follow when the fix is not evident from the sentences. The publishing reference's larger budgets are ceilings for a comment that has to stand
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

Not every review praises. Most say nothing, or a short human line that varies: "Great.", "Nice
one.", "Looks good.", "Looks good enough." Work that earned more gets it, for the one thing that is
actually good, named: "I like that we now handle errors here". Doing the task is not a reason for
praise, and a superlative on a two-line fix reads as sarcasm or as a bot.

## Sound like a person

A colleague talking, not a report: relaxed and never dry, but not chummy, and with no swearing.

- **"We" and "I".** It is a shared codebase: "we could move this", "I'd rather keep it".
- **Sure is sure.** State what you know as a fact. "I think" is for an opinion or a real doubt; on
  every comment it hides which ones are which.
- **Disagree openly, with the reason.** Say it goes against how the library is built, and how,
  rather than hinting.
- **Contractions and short openers are fine**, "Hey, nice work. Though…", when they come naturally.
  The same opener on every comment reads as a template.

Three texts in the right voice. Copy the manner, not the phrases:

> Looks good enough. I like that we now handle errors here. The only thing that bothers me is where
> it lives: we should move this function to another file. It has nothing to do with rendering, and
> two other modules already need it.

> Thanks for the review. I agree, and fixed most of it: the null check, the naming, and the missing
> cleanup. I left the type as it is, because changing it would be overengineering: our tests already
> cover those cases, and a new type would be harder to maintain.

> Hey, nice work. Though I may disagree with the core part of this PR. You see, if we put it here, it
> goes against how we build this library: components don't know about the store, and this one would.

## Ask, or say it straight

| The point | How it reads |
| --------- | ------------ |
| A concrete bug with `file:line` evidence | Direct, as a fact: what breaks, where, and how to see it |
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
