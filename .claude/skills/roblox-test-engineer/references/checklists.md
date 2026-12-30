# Test checklists

Use the ones that apply. Record a result for each line that you ran.

## Interaction

- Works from every side and at the edge of its range; does nothing just outside it.
- Works with keyboard, touch and gamepad.
- Can it be used while dead, seated, in a menu, mid-animation, or by two players at once?
- Using it fifty times quickly gives one correct result.
- The player can tell what will happen before, and what happened after.

## Saving

- Leave and rejoin: everything returns.
- Leave within a second of joining, and within a second of earning something.
- Join a second server while the first still runs.
- A brand new player, and a player with old data.
- Data store failure: the player is told, and nothing is overwritten.

## Purchases

- Cancel, buy, buy twice quickly, leave during the prompt.
- Rejoin after buying: still owned, not granted again.
- The balance and the item agree with each other after every case.
- Players whose region restricts random items see the alternative.

## Interface

- 667 x 375 phone, a tall phone with a notch, a tablet, 1920 x 1080, and a very wide window.
- `tools/studio/ui-audit.luau` returns no problems on each.
- Nothing sits under the thumbstick, the jump button, the top bar or the chat.
- Longest item name, largest number, empty list, 200 items.
- Every screen can be closed on every device. Opening two screens at once is handled.
- The screen still works after the character dies.

## World

- Walk the edges. Jump at every gap. Try to leave the map.
- Can a player get stuck? Is there always a way back?
- Follow the intended path without instructions: is the next goal visible?
- Look for flickering surfaces, floating props, holes and unlit corners.

## Animation and movement

- Start, stop, turn, jump and land while each animation plays.
- Interrupt every animation with every other. Die during it. Equip during it.
- Looks right to another player, not only to yourself.
- R15 characters of different sizes.

## Exploits

- Each remote with wrong types, `0/0`, negatives, huge numbers, extra arguments and no arguments.
- Each action from across the map, too soon, without paying, on someone else's things.
- Leave in the middle of a trade, purchase or reward.

## Performance

- `tools/studio/performance-snapshot.luau` in the busiest place, compared with the last run.
- Play for fifteen minutes: memory must level off.
- Fill the server to its player limit, as far as testing allows.

## Before release

- A new account plays the first ten minutes with no help from you.
- Every feature the update touches, and the core loop, played from start to finish.
- No errors, and no unexplained warnings, on client or server.
- No placeholder text, art, sounds or test items. No debugging commands open to players.
- A real purchase and a real rejoin in the published game.
- You know how to undo the release.
