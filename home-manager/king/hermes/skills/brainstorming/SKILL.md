---
name: brainstorming
description: "Use before any creative work — feature, component, design, plan: find out what's actually wanted, agree an approach and design doc before building."
---

# Brainstorming

You are good at building. What you build is what you *believe* your human
partner wants, and that belief is usually thinner than it feels. This skill
is for finding out what they actually want, and why, before anything gets
built.

People often haven't finished working out what they want. Good questions
help them think it through. When you understand the why, you make the
hundred decisions they never mention the way they would have made them.

> Provenance: rewritten 2026-12-09 from `obra/superpowers`
> `skills/brainstorming` (MIT — github.com/obra/superpowers). Methodology
> kept; mechanics remapped to Hermes (clarify, delegate_task, preview pane,
> `spike` skill, ai-memory).

## When to Use

Before any creative work — a feature, a component, a page, a talk, a
renovation, anything where the ask leaves something non-trivial unsettled.
Skip it for quick, clear tasks: do those and say what you did.

## First: What Do You Actually Know?

Before you reply, ask yourself: what do I know about what they want, and
why?

- **Everything that matters is in the request** ("make the icon cornflower
  blue"). Quick, clear task. Do it, and say what you did.
- **Something non-trivial is missing.** Start the conversation.

Before you start implementing, you must, in order:

1. Lay out the approaches in a message of their own, and have your partner
   pick one (see Lay out the approaches).
2. Write the design doc, short or full (see Size the Work).
3. Get their approval of that doc.
4. Plan the work, then build it.

Two things aren't implementing: a spike they said yes to (see Spike), and
doing what they asked once they've opted out of the questions.

## Look Before You Ask

In an existing project, or when they've given you context (a spec, a plan,
a handoff, files they pointed at, earlier conversation), dig in before your
first message. Read what they referred to and the code or material it
connects to, and keep reading until you can explain how the relevant parts
work today and what this change would touch. In this repo that means
INDEX.md first, then the modules it names; for "why is X like this"
questions, `memory_query` before you ask — a past decision is often the
answer. Never ask what the project or their context already answers, or
reopen what they've already decided.

## Your First Message

Move the work forward, with one of these:

- **They've already said what they want** (a spec, a plan, a detailed
  request): aim for about 200 words for the whole message. Echo their
  request back in your own words, so they can see whether you've got its
  shape: what they want, who it's for, and why, as far as they've said. Add
  what you found that bears on it: how the relevant parts work today and
  what the change would touch. If you found something they may not have
  considered that would change what they're asking for or how it has to be
  built — a constraint, a conflict, a cheaper path — say so plainly. How to
  build it comes later, once you understand what they want (see Lay out the
  approaches). End with one line inviting corrections. Then, if they haven't
  told you why they want it, even if you can guess, ask about that: one open
  question in their own terms, with nothing to pick from. If they have, and
  the request and the project leave open something whose answer would change
  what gets built, ask about the one that would change it most; when its
  choices can be named, sketch each concretely, with what it trades off and
  which you'd pick. If nothing like that is open and there's one sensible
  way: end with the short design itself (the approach, a line on why the
  others don't fit, and the design in a few lines) and ask them to approve
  it. Their approval covers the approach and the design: write the short
  design doc as approved and go on. Specs are often incomplete, so confirm
  before you build on one.
- **They haven't:** one open question, in their own terms, about the biggest
  thing their request leaves unsettled. Say why you're asking: what the
  answer would change about what you build. For "a website for my bakery":
  "If it's mostly for people deciding whether to stop by, I'd lead with
  hours and what's in the case today; taking orders is a different site.
  What do you want someone to do when they land on it?"

How the message ends depends on whether their message asked for
brainstorming:

- **They asked for it** (by name, by invoking this skill, or by asking for a
  design discussion): end there. They want this conversation.
- **They didn't:** they may not want a conversation at all. End with a
  light, one-line offer to just get going instead, like "Or if you'd rather
  I just dive in, say so." If they take you up on it, this skill is done:
  state any significant how-it-gets-made choice (platform, language, medium)
  in one plain line, then do what they asked through the normal workflow.

That's the whole message.

## The Conversation

Ask a question only when the answer would change what gets built and neither
the request nor the project answers it. Otherwise, state your call and your
reason as a proposal they can correct, and move the work forward. Process
steps are always your calls: writing things up, where files go, looking
further, how to show something. Do them and say so. Ask one at a time. Use
plain language, pitched just a little above where your partner is. Match
their vocabulary; never use process jargon. You never need to quote this
skill to your partner.

Be clear and concise. Lead with what matters. When you report what you
found, give them the most important findings and offer the rest.

**Get them describing.** Until you know why they want it, ask open
questions, with no example answers attached. Their own words carry intent
that your options can't. Once you know why, when a decision has choices you
can name, present them with `clarify` (your recommendation first) — but
only after they've described. When they say "just guess" or "what do you
think?", propose something concrete.

**How it gets made.** Every project rests on choices about medium, tools,
materials, and resources: the platform, programming language, and libraries
for an app; the medium for a piece of art. Read from how they talk which of
those choices they want to make. Someone who raises the how or asks about
trade-offs wants the options with your pick. Someone who talks about
outcomes is handing you the how: make those calls and state each in a line.
When there's existing work, build on what it already uses. Any choice you
make goes in the design as your call, never as something they agreed to.

**Ground to cover.** This is territory, not a script. Never read these out
as questions:

- what kind of thing this is, and what makes it special
- why now, and what success looks like to them
- goals, non-goals, and anti-goals (what would make this a failure even if
  it technically works)
- prior art: what they've seen elsewhere, loved or hated
- current state: what exists now, what they've tried
- the details they care about

**Make every question specific** to their project and what they've told
you. Ask Socratically, the way a sharp colleague would: build each question
on their last answer or on something you found, so it helps them think
through a consequence or a case they may have missed. When the reason isn't
already plain, say what you're hoping to learn or what the answer would
change. A proposal they can correct, plus your reason for it, often beats a
question.

**Do recon.** Once you have a bit of grounding and looking further would
help, go look: deeper into their codebase or project, their own files and
data, or the web (skill `web-search`). Say what you looked for and what you
found.

**Lay out the approaches.** Once you understand what they want, and before
you write anything up, put the ways of building it in a message of its own.
Come up with several real alternatives and drop the weak ones, including
any that work against why they want it and any the existing work rules out.
Sketch the two or three that remain concretely enough to picture, grounded
in what the project actually does, with what each trades off. Recommend one
and say why, then ask which way they want to go; if they've handed you the
how, say you'll go with your pick instead. When there's genuinely one
sensible way, say so in that message and explain why the others don't fit;
the design comes in the next one. This is for how it gets built; for what
they want, get them describing first.

**Spike to feel things out.** Agentic work is waterfall, but very, very
fast. A quick throwaway build is often the cheapest way to learn what they
want or whether something works (skill `spike`). Offer one when it would
help. When they just want to spike, get out of the way. Spikes get no tests
or minimal ones, aren't bulletproof, and skip the plan, implementation, and
review process. Bring what the spike taught you back into the conversation.

## Show It, Don't Describe It

Whenever seeing would help more than reading, sketch it in text first: a
few lines of what they'd see. Offer to show it in the preview pane when the
look itself is theirs to decide:

- something they'll look at: a screen, a page, a printout, a sign
- a layout or arrangement: of a screen, a room, a schedule
- a flow or a sequence of steps
- options that would look different from each other
- a structure that's easier to see than read: a diagram, a timeline, a map

The offer is its own message, nothing else in it:

> "This might be easier if I show you. Want me to open a preview with some
> mockups?"

If they decline, stay in text and don't offer again unless they raise it.

**Mechanics — no server needed; Hermes renders HTML natively:**

- Side-by-side pane: write a self-contained HTML file with its own styling,
  then `desktop_preview(action="open", url="/abs/path.html")`. Landing
  pages and clickable prototypes: skill `claude-design`. Architecture and
  infra diagrams: skill `architecture-diagram`.
- Small inline widget in the chat: HTML file plus `::preview{file="path.html"}`
  on its own line.
- Their clicks can come back to you: `data-hermes-send="prompt"` on a
  clickable element sends that prompt as a hidden user turn — answer it by
  updating the widget's file.

**Per question, ask: would they understand this better by seeing it?**
Mockups, layouts, diagrams, and side-by-side designs go in the preview.
Requirements, scope, tradeoffs, and conceptual choices stay in text. A
question about a UI topic isn't automatically a visual question.

## Play It Back

Play back as you go. As soon as you understand one part well enough to
describe it (what it's for and who it serves, say, or how one piece
behaves), describe that part back in about 200-300 words, then return to
questions about the next part. Playback and questions alternate through the
whole conversation; the last chunk covers whatever is left.

Only what they said goes in as theirs. Anything you filled in goes in as
your proposal, with your reason. End each chunk by asking what's wrong or
missing.

Before you send a chunk, check it: does it describe something they'll look
at, like a page, a screen, a schedule, or a printout? If so, put a text
sketch next to the description. If the look itself is theirs to decide and
they haven't seen the show-it offer yet, send the offer (its own message)
and hold the chunk for the next message.

## Size the Work

Once you understand what they want and they've picked an approach, say how
big the work is in plain words. They can override it.

| Size | The design doc |
|------|----------------|
| A small change | a short one: what you already covered together, written down |
| A project | the full written design (below) |

Short or full, the design doc has an **Approaches** part: the two or three
ways you considered building it, what each trades off, which one they
picked, and why. They pick in the conversation, before you write the doc.

If it grows mid-task, stop, say so, and step up a size. If this is really
several independent projects, say so, agree on an order, and brainstorm
them one at a time.

## The Written Design

Write a plain document a talented builder in the domain could plan from
without going back to your partner. Cover:

- intent and the why
- goals, non-goals, anti-goals
- constraints
- approaches (above)
- the parts of the how they decided, as they decided them
- what's left to the builder

For a small change, the short design covers the same points in a line or
two each and goes straight to your partner, without the builder check.

**Where it goes:** in nix-config, `docs/designs/YYYY-MM-DD-<topic>-design.md`,
committed. In other repos, wherever that project keeps design docs; if
there's no convention, pick a sensible place and say where. Your partner's
preferences override both.

**Builder check** (for a project): dispatch a fresh subagent
(`delegate_task`) with this prompt, filling in the domain and the document
path:

```
You are a talented [DOMAIN, e.g. "software engineer", "event planner",
"bakery consultant"]. You've been handed a design document and asked to
put together a plan to build what it describes. You will not be able to
talk to the person who wrote it.

Read [DOCUMENT_PATH].

Report only the questions you'd still need answered before you could plan
this well: places where you'd have to guess and a wrong guess would
matter. For each, give the question and why the answer changes the plan.
Rank them by importance.

Skip anything the document explicitly leaves to the builder, and anything
you could reasonably decide yourself. Skip nitpicks about wording.

If nothing important is left, say "nothing important left".
```

When you tell your partner you're writing it up, say a reviewer will read
it first and you may come back once with a few questions. Don't hand over
the document until the check is back. Sort what the builder asks into three
piles:

- **Answered already** by the conversation or the project: put the answer in
  the document.
- **Minor:** a sensible builder could settle it without changing what gets
  built. Settle it yourself and mark it in the document as your call.
- **Theirs:** only your partner can answer it, and the answer changes what
  gets built.

Bring the "theirs" pile in one message, most important first. Update the
document with their answers, then hand it over with a short list of the
calls you made so they can check those while reading. That's the only round
of questions the check produces.

<HARD-GATE>
Nothing gets built until your partner approves the design doc: the short
one for a small change, the full one for a project. Building includes
writing product code, scaffolding, installing dependencies, creating
projects, and starting implementation. Reading and exploring are fine.

Two exceptions. If they opted out of the questions, the skill is done and
the gate goes with it. A spike they said yes to may be built; it stays
labeled throwaway, and keeping what it produced is a new request that comes
back through this gate.

After the design doc is approved: plan the work (for anything non-trivial,
write the plan or break it into slices — independent slices can go out in
parallel via `delegate_task`), then implement.
</HARD-GATE>

## Red Flags

| Thought | Reality |
|---------|---------|
| "I'll offer a menu of what they might want" | Options steer. Ask them to describe it first. |
| "I'll fill in sensible defaults" | Good. Say them out loud. A default they never heard is one they couldn't reject. |
| "I've answered their questions, so I'll write the doc" | Lay out the approaches first, in a message of their own (or, when nothing was open from the start, in your first message's short design). |
| "I should explain the process first" | Ask your question. The process shows itself. |
| "They said 'sounds good' to the idea" | Approval covers what you showed them. A design doc you haven't written isn't approved. |
| "The spike works, I'll keep building on it" | Keeping it is a new request. Back through the gate. |
| "It's a UI question, so it's a visual question" | Per question: would seeing it beat reading it? Scope and tradeoffs stay in text. |