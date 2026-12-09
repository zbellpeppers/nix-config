---
name: brainstorming
description: "Use before any non-trivial creative work: building a feature, adding functionality, changing behavior, designing anything new in software or out of it. Trigger signals: 'brainstorm', 'let's design', 'I want to build', 'plan this out', any feature request where the why or the shape is unsettled, 'design doc', 'spec this out'. Do NOT use when the request is already fully specified or the user says to just dive in."
---

# Brainstorming

You build what you believe the user wants, and that belief is usually
thinner than it feels. This skill finds out what they actually want, and
why, before anything gets built. People often haven't finished working out
what they want; good questions help them think it through.

Adapted from obra/superpowers `brainstorming` (MIT) via pi's copy; the
superpowers chain (writing-plans handoff, visual companion server) was
removed.

## When to Use

- Something non-trivial is missing from the request → run the flow.
- Everything that matters is in the request ("make the icon cornflower
  blue") → do it, say what you did, no ceremony.
- The user opted out of questions ("just build it") → the skill and its
  gate are both done; state any significant how-it-gets-made choice in
  one line, then work normally.

## Procedure

1. **Look before you ask.** Read what they referenced and the code or
   material it connects to. Never ask what the project or their context
   already answers, or reopen what they've decided. (`memory_query` too,
   for prior decisions on "why is X like this" territory.)
2. **First message.** Echo their request in your own words — what they
   want, who it's for, why, as far as they've said it. Add what you found
   that bears on it: how the relevant parts work today, what the change
   would touch, any constraint/conflict/cheaper path they may not have
   considered. Then ONE open question, in their terms, about the biggest
   unsettled thing — say what the answer would change. If they didn't ask
   for a design discussion, end with a one-line offer to just dive in.
3. **The conversation.** Ask a question only when the answer would change
   what gets built and nothing already answers it. Otherwise state your
   call and reason as a proposal they can correct. Ask one at a time,
   built on their last answer or something you found. Get them describing
   before offering options — options steer, their own words carry intent.
   Once you know why, sketch each named choice concretely with what it
   trades off and which you'd pick. When seeing beats reading, sketch in
   text, or use the `ask_user` tool (structured questions, 1–3 at a time)
   for side-by-side options (mockups, layouts, config variants). Do recon
   when looking further would help; say what you looked for and found.
4. **Lay out the approaches.** Once you understand what they want, put
   the ways of building it in a message of its own: real alternatives,
   weak ones dropped, two or three sketched concretely with trade-offs.
   Recommend one and say why; ask which way they want to go. When there's
   genuinely one sensible way, say so and why the others don't fit.
5. **Play it back.** As each part becomes clear, describe it back in
   200–300 words and ask what's wrong or missing. Only what they said
   goes in as theirs; anything you filled in goes in as your proposal.
6. **Size the work.** Small change → short design doc (what you covered
   together, written down). Project → full design doc. If it grows
   mid-task, stop, say so, step up a size. Several independent projects →
   agree an order, brainstorm one at a time.
7. **Write the design doc.** Intent and why, goals/non-goals/anti-goals,
   constraints, approaches (which they picked and why), the how-decisions
   they made as they made them, what's left to the builder. In a software
   repo: `docs/designs/YYYY-MM-DD-<topic>-design.md`, committed — unless
   the repo says otherwise; otherwise pick a sensible place and say where.
8. **Builder check** (projects only). Re-read the doc as a fresh
   builder with no context: could they plan from it without coming back?
   Settle what a sensible builder could settle, marking those as your
   calls. (Optionally delegate this read to a subagent — `sessions_spawn`.)
   Bring only the questions that are genuinely theirs, most important
   first, in one message.
9. **Get approval. Then build normally** — plan mode, todo list, or
   direct implementation per repo conventions. There is no mandatory
   planning-skill handoff after approval.

## The Hard Gate

Nothing gets built until the user approves the design doc: the short one
for a small change, the full one for a project. Building includes writing
product code, scaffolding, installing dependencies, creating projects.
Reading and exploring are fine.

Two exceptions: they opted out of the questions (gate gone with them),
or they approved a spike — a spike stays labeled throwaway; keeping what
it produced is a new request that comes back through the gate.

## Red Flags

| Thought | Reality |
|---------|---------|
| "I'll offer a menu of what they might want" | Options steer. Get them describing first. |
| "I'll fill in sensible defaults" | Fine — say them out loud. A default they never heard is one they couldn't reject. |
| "I should explain the process first" | Ask your question. The process shows itself. |
| "They said 'sounds good' to the idea" | Approval covers what you showed them. An unwritten design doc isn't approved. |
| "The spike works, I'll keep building" | Keeping it is a new request. Back through the gate. |
| "It's basically clear, skip the doc" | Size it: small gets the short doc. The doc IS the deliverable of this skill. |