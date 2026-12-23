# Answering a thread

A reply is not a review. A review opens a subject; a reply closes one. `changes-review`'s
`references/publishing-a-review.md` owns how a review is composed and is deliberately **not** reused
here — most of it is about earning standing across a whole diff, and a thread reply has standing
already: someone asked you a question.

What carries over is that reference's gate, adapted below to a thread reply — this is the reply's
own gate, not a copy of the review's.

## The gate

Nothing goes out that has not been established:

- **A demonstration, or no claim.** A `reject` needs evidence a reader can check — a quoted default,
  a link to release notes, a traced call path, a command and its output. "I don't think that's right"
  is not an answer.
- **A green build, or no fix reply.** Never say a thing is fixed before the repo's own checks pass on
  it. This is the ordering that catches a wrong justification: in the run behind
  `verifying-a-claim.md`, the only reason a fabricated claim did not reach the pull request was that
  the fix would not compile.
- **The right version, or no framework claim.** See `verifying-a-claim.md`. A claim about library
  behavior sourced from memory or from the wrong artifact does not ship.
- **No verdict you did not execute.** If it was not verified, its verdict is not `fix` or `reject`.

## How a reply reads

Short, and answering rather than opening, in the voice of `review-voice.md`, **Sound like a person**
and **Plain**. One paragraph is normal; the length is set by the evidence, not by the effort you want
to show.

A disagreement gives the simple reason first, then the evidence, then as much of the mechanism as
makes the reason convincing. A sentence or two of why is welcome; the full history is not.

- **The answer first**, in the first clause. "In short, `AnyStore` requires the wrong members." Not a
  preamble, not a restatement of the question.
- **The real symbols.** Reproduce the actual declaration, default, or line in a fenced block,
  unedited — never a description of it; if you cut lines from the middle, say how many and from
  where. Where a claim turns on a chain of resolution, walk it with the real values and label the
  steps: `Before: DeepMapStore<T> extends MapStore  // FALSE`.
- **Evidence with a link** where one exists — release notes, the source line, the changelog entry.
  A link is what turns a contradiction into a fact.
- **Concede immediately and plainly** when the commenter is right. "Hmm, I missed that part." A reply
  that concedes cheaply is trusted on the things it does not concede.
- **Say when your own point is weak.** "Maybe the least impactful of these." It costs nothing and it
  is the difference between an argument and a report.
- **Hand the decision back.** "Once again, your call." "Say the word and I'll drop the commit." The
  pull request belongs to whoever opened it, and a reply that issues instructions gets resisted on
  procedure instead of read on substance.
- **Answer the next objection** when you can see it coming. Naming the obvious counter-argument and
  addressing it saves a round trip and reads as having thought about it.
- **Never mirror the commenter's register.** A bot's confident phrasing is not a reason to be
  confident back.

## A reply that reports a fix

Shorter still, and a different job: the finding does not need re-explaining, because the fix is the
answer. One or two sentences: that it is fixed, and what behaves differently now. Add why only when
the fix is not the obvious one.

| To | Reads like |
| -- | ---------- |
| A person | You're right, fixed. If the cluster gets disabled during the run, we now skip it. |
| A bot | Fixed in `<sha>`, with a test. |
| A person, after a review with several points | One reply: what you fixed, then what you left and why |

**Checks stay out unless they matter to the reader.** Mention one when the commenter asked how it was
tested, or, in one short clause, when the change is large or the system complex enough that "fixed"
alone would not reassure them. Name only a check that ran this session. A check that did not run goes
in the report to the user, and in the reply too when the commenter asked for it.

Do not restate the original claim, do not re-derive the mechanism, and do not thank a bot.

## Per verdict

| Verdict | Reply | Resolve |
| ------- | ----- | ------- |
| `fix` | That it is fixed, and what behaves differently now | Yes, if the root was a bot |
| `reject` | The evidence that refutes the premise, or the narrower true claim | Yes, if the root was a bot |
| `already-addressed` | The line or commit that handles it. `isOutdated` is the hint that led you here | Yes, if the root was a bot |
| `discuss` | The tradeoff, with a recommendation and no verdict | **Never** — it needs a human answer |
| `defer` | Why it is not being done now, plainly | Yes, if the root was a bot. Always listed in the report |
| `ack` | Nothing, or one line | Yes, if the root was a bot |

`discuss` triggers on **authority, not difficulty**: the finding is correct and the decision belongs
to a person because it is about scope, architecture, or product. A hard fix you are confident about is
still a `fix`.

Its second trigger is **unverifiability**: a claim about observable output that no probe could settle.
The reply says what could not be observed and why, and asks the author to confirm. Rejecting an
unobserved claim asserts something you did not check, in public, under your own name.

`defer` always appears in the report even though its thread is closed. A deferral nobody can see is
backlog that does not exist yet.

## Asking for the next look

Author mode only, once the head holds every fix the replies name — the precondition is in the skill
body. The requests are shown with the replies at the confirmation.

- **Each human whose thread you answered with a pushed fix** — `gh api -X POST
  repos/<owner>/<repo>/pulls/<N>/requested_reviewers -f 'reviewers[]=<login>'`. Not for a thread
  answered only with `reject` or `discuss`, and not while that human's reply is a held draft.
- **A bot whose review is already on this pull request** (`pulls/<N>/reviews`), when the fixes
  change code — logic, tests, an interface, configuration — not only formatting, comments, names,
  or docs. For Copilot: `gh pr edit <N> --add-reviewer "@copilot"` — the name
  `gh` takes, not the login its reviews carry; GitHub Enterprise Server does not support it.

Fixes not on the head yet: list the requests under `Re-request:` as pending, for whoever pushes. A
request GitHub refuses is reported, not retried.
