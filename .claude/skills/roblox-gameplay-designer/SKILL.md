---
name: roblox-gameplay-designer
description: Designs original Roblox gameplay - core loops, mechanics, player decisions, goals, onboarding, difficulty, pacing, social play and reasons to return. Use when inventing or judging a game idea, when a game feels boring, repetitive, confusing or like every other simulator, when designing a mechanic, quest, enemy, minigame or tutorial, or before building any new feature that players will interact with.
---

# Roblox gameplay designer

Design what the player decides, not only what they do. If the best choice is always obvious, there is no game yet,
however good it looks.

## Starting from an idea

1. **Say it in one sentence**: players ___ in order to ___, and it is different because ___.
2. **Find the decision.** What does a player weigh up every ten to thirty seconds? Good decisions trade one
   valuable thing for another: safety for speed, now for later, alone for together.
3. **Make it physical.** Roblox players move characters through a shared 3D place. Put the decision in space and
   between people, not in a menu.
4. **Prototype with grey boxes and no rewards.** If it is not interesting to do for five minutes for nothing,
   change the mechanic. Rewards hide a dull loop for a day and then make it worse.
5. **Then** add goals, progression, theme.

Write the result in `docs/GAME_DESIGN.md`.

### Originality check

Name the two nearest existing games. What would a player notice is different within one minute, with the theme
removed? "Click, sell, buy a better clicker, open eggs, rebirth" with new pets is not a design.

Ways to find something fresh:

- Combine two loops that pull against each other: building a place while something slowly takes it apart.
- Turn a cost into a mechanic: carrying is slow, so do you make two trips or ask for help?
- Give players different information, tools or views, so that they need each other.
- Change the space over time: tide, weather, light, decay.
- Take one verb and go deep: ten interesting ways to throw, rather than ten verbs.

## The three loops

| Loop | Length | Must provide |
| --- | --- | --- |
| Moment | 5 to 30 seconds | A decision, an action, clear feedback |
| Session | 5 to 20 minutes | A goal with a beginning and an end, rising tension, a natural stopping point |
| Return | Days | Something unfinished, something new, someone to meet |

Each loop feeds the next. If a session goal is only "more of the number", design a real one: a place to reach, a
thing to finish, a story to see through.

## Against repetition

A player doing something for the fiftieth time should face a different situation than the first time. Vary the
situation, not only the numbers:

- New combinations of a few well-understood pieces, rather than many pieces used once.
- Abilities that change how you play. +10% changes nothing.
- Events that make players drop their routine for two minutes.
- Other players, who are the best source of surprise. Give them reasons to help, trade, race or show off.
- Remove steps that never involve a choice. Automate them, or cut them.

## The first ten minutes

Most players who leave do so here. Script it second by second:

- **0 to 10 s**: control of the character, and something worth walking towards in view.
- **By 30 s**: the core action, done successfully, with strong feedback.
- **By 2 min**: the first decision, and the first thing earned.
- **By 5 min**: a goal the player chose or understands, that takes longer than now.
- **By 10 min**: a glimpse of something far better, and a first contact with another player.

Teach by placing things so that the right action is the natural one: light, paths, a locked door next to its
key. Use words last, a few at a time, at the moment they are needed. Never open with a page of text or a shop.

## Feedback

Every action answers three questions at once: did it work, how well, and what now? Scale the answer to the
importance: a small sound for a common action, and light, camera, sound and a pause for a rare one. If everything
is loud, nothing is.

## Difficulty and balance

- Let players choose their risk rather than setting one level for all.
- A failure should teach something, cost a little, and lead quickly to another try.
- Balance with numbers in `Config`, changed one at a time, and watched in play. Write down what you expect first.
- Check the extremes: the weakest new player, the strongest regular, a full server, a server of one.

## Playing together

Most sessions are with strangers or friends. Decide what a player gains from others being there. Prefer goals that
several people contribute to without being able to ruin it for each other. Assume no voice and little chat: make
cooperation readable from movement.

Most players are on phones, and many are children. No mechanic should need precise aiming or fast typing, and
nothing should rely on pressure, shame or gambling to hold attention.

## Handing over a mechanic

Give the engineer and the tester:

- The goal, in one sentence, for `features.toml`.
- What the player sees, does and decides.
- Rules with numbers, and what happens at the limits.
- What happens with zero, one, and many players.
- Feedback for success, failure and "not yet".
- How we will know that it is fun: what to watch for in a play test.

Then work with `roblox-economy-designer` on rewards, and `roblox-interface-designer` on how it is shown.
