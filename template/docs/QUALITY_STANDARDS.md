# Quality standards

What "good enough to ship" means for this game. Check a feature against the parts that apply before marking
it `verified`, and check the whole list before a release. If something is knowingly not met, write it in
`NEXT_TASKS.md` instead of lowering the bar here.

Looking complicated is not the same as being good. One clear idea, finished, beats five half-built ones.

## Gameplay

- A player makes a real choice at least every 30 seconds, and the best answer is not always the same.
- The core action is enjoyable for five minutes with rewards switched off.
- The fiftieth time differs from the first: in situation, not only in numbers.
- Something new to do, see or decide in every session of the first week.
- Every action answers: did it work, how well, what now?
- Someone who knows the genre can say what is different here within one minute of play.

## Looks

- Follows the art direction in `GAME_DESIGN.md`: palette, shapes, materials, light.
- No default grey plastic, placeholder text or art, floating props, or flickering surfaces.
- Lighting is chosen, not left at its defaults, and still reads well at the lowest graphics level.
- Movement starts and stops with weight. Nothing slides or snaps.
- Effects show what matters. If removing one loses no information or feeling, remove it.

## Technical

- `lune run tools/check` passes.
- The server decides every result, and each remote refuses bad input. Refusals have tests.
- Leaving, rejoining, a full server, a late joiner and a data store failure have all been tried.
- No errors in either console during a full play session.
- Within budget at the busiest spot: under 1,000 draw calls and 1,000,000 triangles, memory level after 15
  minutes, own scripts under 3 ms a frame.
- Tried on a real phone. Until then, phone support is UNVERIFIED.

## Player experience

- In control within 10 seconds, first success within 30, first reward within 2 minutes.
- A new player reaches the first goal with no help from you and no wall of text.
- Everything works with touch, keyboard and gamepad. Buttons are at least 44 pixels, text at least 14.
- Every refusal says why, next to where the player is looking.
- Nothing depends on sound alone or colour alone. Reduced motion is respected.
- Paying is never needed, and never pushed.
