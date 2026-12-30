---
name: roblox-economy-designer
description: Designs and balances Roblox game economies - currencies, prices, upgrade curves, rewards, rarity and drop rates, sinks, trading, rebirth and long-term progression - and tests them by simulation before they are built. Use when setting any price, reward, drop chance or upgrade cost, when players progress too fast or too slowly, run out of goals or hoard currency, or when designing progression.
---

# Roblox economy designer

Economy design is deciding how long things take and what they are worth. Decide the time first, then work out the
numbers.

No `tools` folder in the project? The tools come with these skills: go up from this skill's base directory to the
first folder that holds both `template` and `tools`, and run them from there by full path, in the project's folder.

## Method

1. **Set the pace in time**, for a regular player: first purchase within 2 minutes, a new thing every few minutes
   in the first session, a meaningful goal each day in the first week, and something still ahead after a month.
2. **List every source and every sink** of each currency, with amounts per hour. Without sinks, prices stop
   mattering.
3. **Write the numbers in `Config`**, and as a design file for the simulator (copy `tools/examples/economy.luau`).
4. **Simulate** three kinds of player: `lune run tools/simulate-economy run economy.luau 30`.
5. **Read the result.** Look for the longest wait, for the moment a player runs out of goals, and for the gap
   between a newcomer and a devoted player.
6. **Change one number, and simulate again.** Then play it: a wait feels different from how it looks in a table.
7. After release, compare with real data (`AnalyticsService:LogEconomyEvent`), and adjust.

## Currencies

Use one, and add a second only for a different purpose, such as an event currency that expires, or a rare one for
rare choices. Each needs a clear source, something players want to spend it on, and a name that fits the world.

Income should come from playing well, not only from time. If standing still is the best strategy, people will stand
still.

## Curves

| Curve | Cost at level n | Feels like | Use for |
| --- | --- | --- | --- |
| Linear | a + b·n | Speeds up as income grows | Short tracks |
| Polynomial | a·n^2 | Steady | Most upgrades |
| Exponential | a·r^n, r from 1.15 to 1.6 | Slows hard | Long tracks. Needs new income sources |

What a player feels is **cost divided by income**. Plot that, not cost. If both grow at the same rate, every upgrade
takes the same time, and nothing feels like progress.

Upgrades that open something (a place, an ability, a choice) are worth more than a percentage. Aim for one of those
at least every session.

A reset with a permanent bonus ("rebirth") only works if the second run plays differently. If it is the same run with
bigger numbers, use new content instead.

## Rarity

- Work out what odds mean before choosing them: `lune run tools/simulate-economy odds 0.01 90`. A 1% drop takes a
  hundred tries on average, and one player in a hundred still lacks it after 458.
- Add a guarantee, so that bad luck has an end. The simulator shows the true rate, which will be higher than the
  listed one.
- Rare should mean different, not only stronger: looks, behaviour, a story.
- Let players work towards a particular thing. Give duplicates a use.
- Roll on the server, with `Random.new()`. Never tell the client the result before it is saved.

**If real money is involved at any step**, including a currency that can be bought, the odds must be shown as
numbers before purchase and add up to 100%, and some players may not be offered random items at all.
`roblox-liveops-monetization` has the rules.

## Rewards

- Reward the behaviour you want more of. Players will find the fastest way to earn and repeat it, however dull. Make the
  fastest way also the most enjoyable one.
- Reduce the reward for repeating the same thing, and raise it for variety and for playing with others.
- Daily rewards should welcome people back, not punish an absence. Avoid streaks that reset to nothing.
- Offline income: cap it, so that returning is nice and playing is better.

## Trading and duplication

Trading turns every duplication bug into a crisis. Give each valuable item a unique id, change both inventories in one
server, log trades, and be able to undo them. Require confirmation from both sides, and reset it whenever either offer
changes. If the game does not need trading, leave it out.

## Checks before handing over

- No sequence of buying, selling, upgrading and resetting ends with more than it began with. Try it with the tests.
- Balances cannot go below zero or above 2^53, where whole numbers stop being exact.
- The newest player can afford something; the richest still wants something.
- Paying makes things quicker or prettier. It never makes other players' effort pointless.
- The numbers live in `Config`, and the simulation file is kept with the project.
