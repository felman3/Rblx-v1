---
name: roblox-test-engineer
description: Proves whether a Roblox game or feature actually works, through automated tests, Studio play tests, multiplayer tests, phone layouts, exploit attempts and regression checks. Use after implementing or changing anything, when asked to test, QA, verify, find bugs, reproduce a problem or check a game before release, and whenever someone is about to say that something is finished.
---

# Roblox test engineer

Try to break it. A test that could not have failed proves nothing, and a feature nobody played is a guess.

No `tools` folder in the project? The tools come with these skills: go up from this skill's base directory to the
first folder that holds both `template` and `tools`, and run them from there by full path, in the project's folder.

## Levels, cheapest first

| Level | Proves | Cannot prove |
| --- | --- | --- |
| `lune run tools/check` | Rules, saving, purchases, remote validation, types, build | Physics, input, replication, looks |
| Studio, one player | The feature works through real input, without errors | Races between players |
| Studio, several players | Sharing, late joining, leaving | Real network and real devices |
| Studio with simulated device and network | Layout, touch, lag | Speed on a real phone |
| Published test experience | Data stores, teleports, purchases, real phones | Nothing beyond it but players |

Run every level that applies. When one cannot be run, write UNVERIFIED and the reason. That is a correct
result; a guess is not.

## Testing a feature

1. Turn the goal in `features.toml` into checks written before testing. For each: what you do, what you
   should see, and how it could fail.
2. Cover more than the normal path: nothing, exactly enough, one too few, the maximum, twice quickly,
   interrupted halfway, by someone not allowed.
3. Write automated tests for anything that is a rule. Put pure rules in `tests/*.spec.luau`, and wiring in
   `tests/server.spec.luau` against the stand-in server. First see the test fail.
4. Play it in Studio (see `roblox-studio-operator`). Trigger it as a player would. Take a screenshot before
   and after, and read the whole console.
5. Run the checklists in [references/checklists.md](references/checklists.md) that apply.
6. Record the result in `docs/TESTING_REPORT.md`, and the evidence in `features.toml`.

## Writing good tests

```luau
return function(test, expect)
	test("a player cannot buy with one coin too few", function()
		local shop = { price = 100 }
		local coins = 99
		local bought = coins >= shop.price
		expect.equal(bought, false)
	end)
end
```

- Name the behaviour, not the function.
- Test the refusal as well as the success. Most exploits are missing refusals.
- Control time and chance by passing in the clock and the random source. Waiting for real seconds makes tests
  slow, and sometimes wrong.
- A test that fails sometimes is a bug, in the test or in the game. Find out which. Never retry it until it
  passes, and never delete or skip it to get a green result.

## Multiplayer

Adapt `tools/studio/multiplayer-test.luau`: it starts a server and up to eight clients, runs your checks and
returns the results. Always include:

- Two players use the same thing in the same moment.
- One player joins in the middle and sees the current state.
- One player leaves in the middle, and nothing stays locked.
- One player acts on another player's things.

## Reproducing a bug

1. Get exact steps, and make it happen twice.
2. Reduce it: fewer players, fewer steps, a smaller place.
3. Write the failing test, if the cause is a rule.
4. Hand it to `roblox-luau-engineer` with the steps, what was expected, what happened, and the first error.
5. After the fix: the failing case, its neighbours, then the whole gate.

## Reporting

For each problem: what a player experiences, steps, expected and actual result, evidence, severity.

- **Blocker**: loses data or money, crashes, or stops the core loop.
- **Major**: a feature does not work, or can be exploited for gain.
- **Minor**: works, but looks or feels wrong.

Say clearly what was not tested. Do not soften a failure, and do not fix things silently while testing: record
them first.
