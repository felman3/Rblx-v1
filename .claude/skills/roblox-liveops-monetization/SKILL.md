---
name: roblox-liveops-monetization
description: Plans and builds how a Roblox game earns, grows and stays alive - game passes, developer products, subscriptions, shops, odds disclosure and policy rules, analytics, retention, configs and A/B tests, events, updates, notifications and release steps. Use when adding anything bought with Robux, choosing what to sell, reading game statistics, planning an update or event, preparing a launch, or checking Roblox policy.
---

# Roblox live operations and monetisation

Sell things people are glad they bought, measure what happens, and update without breaking anything. Many players are children: no pressure,
no tricks, nothing they would regret.

`roblox-economy-designer` owns prices in game currency. `roblox-luau-engineer` owns the code that grants purchases.

No `tools` folder in the project? The tools come with these skills: go up from this skill's base directory to the
first folder that holds both `template` and `tools`, and run them from there by full path, in the project's folder.

## What to sell

| Kind | Suits |
| --- | --- |
| Game pass | A lasting benefit bought once: extra space, a look, private areas |
| Developer product | Things that are used up: a revive, a pack, a gift for the server |
| Subscription | A steady monthly benefit for regulars. Cannot come in exclusive tiers |
| Private servers | Playing with friends. Almost free to offer |

Good offers: more ways to express yourself, comfort, sharing with others, supporting a game you like. Poor offers: removing an annoyance you put
there, winning against other players, a mystery box with no other way to get what is inside.

- The game must be good without paying. Offer nothing in the first minutes, before the player understands the value.
- Show the price, what it does, and for how long, before the prompt. One tap opens it, and no accidental taps.
- No false countdowns, no shaming, no "last chance" that returns tomorrow.
- Start with three or four offers. Add more when you know what players want.

Creating, changing or repricing a product acts on the user's account. Prepare names, descriptions, prices and icons, then ask.

## Rules that get games removed

Check the current text before release: `lune run tools/rbxdocs page production/monetization/paid-random-items`.

- **Paid random items** means any chance-based outcome reached with Robux, or with a currency that Robux can buy. Luck boosts and guarantees
  count too.
  - Show every outcome with its odds as a percentage before purchase, adding up to 100%.
  - Update the numbers when a boost is active or an outcome is used up. Label the button "Details" or "Info", not only an icon.
  - Call `PolicyService:GetPolicyInfoForPlayerAsync`. If `ArePaidRandomItemsRestricted` is true, offer a direct purchase, a free way to earn it,
    or a fixed order known in advance.
- **Trading** purchased items only where `IsPaidItemTradingAllowed` is true.
- Never reward watching an advert with a random item.
- Do not send players to buy on another website.
- Fill in the content questionnaire truthfully, and again when the content changes.

If the policy call fails, act as if the player is restricted.

```luau
--!strict
-- True only when we know that random items may be sold to this player.
local PolicyService = game:GetService("PolicyService")

local function mayBuyRandomItems(player: Player): boolean
	local ok, policy = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	return ok and policy.ArePaidRandomItemsRestricted == false
end

return mayBuyRandomItems
```

Passes can offer a **free trial** for one session, during which the player counts as an owner. Anything saved must use `GetPassOwnershipAsync`.
Details are in the purchases reference of `roblox-luau-engineer`.

## Measuring

Decide what question you are asking before adding an event. Start with these:

1. **Onboarding funnel**: `LogOnboardingFunnelStepEvent` for 5 to 8 steps of the first session. It shows where people give up.
2. **Economy**: `LogEconomyEvent` for each source and sink, after it has succeeded.
3. **Core loop**: one custom event per completed loop, with a field for how it ended.

Events are limited by server and by the number of different names, so put variety in custom fields. Log on the server.

Read in this order, and fix the first weak one: first-session length and funnel, then day 1 return, then day 7, then day 30, then income. More
advertising for a game that people leave wastes the money.

| Weak | Usually means |
| --- | --- |
| People leave in the first five minutes | Loading, confusion, or nothing interesting yet |
| Day 1 return | The loop is not satisfying, or ends without a reason to come back |
| Day 7 return | No longer goal, too little variety |
| Day 30 return | No community, no new content |

Compare with similar games on the dashboard, not with numbers from memory. A few dozen players prove nothing.

## Changing things safely

- **Configs** (`ConfigService`) change values in minutes without a new version. Use them for tuning, for event dates, and as an off switch for new
  features. Always have a default in code, for when the value is missing.
- **Experiments** compare values between groups of players for 14 to 60 days. Change one thing, and decide in advance what counts as success.

```luau
--!strict
local ConfigService = game:GetService("ConfigService")

-- A number from the live configuration, or the default if it is missing or unusable.
local function tuned(key: string, default: number, low: number, high: number): number
	local ok, value = pcall(function()
		return ConfigService:GetConfigAsync():GetValue(key)
	end)
	if ok and type(value) == "number" and value >= low and value <= high then
		return value
	end
	return default
end

return tuned
```

## Updates and events

Small and regular beats large and rare. Each update needs something new to do, something fixed that players complained about, and a note
written for players. Events should change how the game is played for a while, not only add another currency. Earned rewards should stay
earned.

Plan an update that one person can finish and test in the time available. Leave the week after a big one for fixes.

## Releasing

1. All of `roblox-test-engineer`'s "Before release" list, in the separate test experience.
2. Old and new servers will run together for a while. Data written by one must not break the other.
3. Write down how to go back: which version, and what happens to data saved in the meantime.
4. **Ask the user to publish**, or for clear permission to do it. Never publish on your own initiative.
5. Choose a quiet hour. Restart servers for the update only if you must.
6. Watch errors, crashes, joins and purchases for the first hour. Go back early rather than late.
7. Record it in `docs/CHANGELOG.md`.
