---
name: roblox-interface-designer
description: Designs and builds Roblox interfaces - HUD, menus, shops, inventories, notifications, prompts, navigation, controls and transitions - that work on phones first and also with keyboard, mouse and gamepad. Use for any ScreenGui, BillboardGui or menu work, when an interface looks generic, cluttered or broken on some screens, when choosing controls or key bindings, and when text, buttons or icons need improving.
---

# Roblox interface designer

Most Roblox sessions happen on phones, held in two hands, with thumbs covering part of the screen. Design for that,
then widen it.

If the project has its own visual style guide or a skill for that specific game, follow it for looks. This skill still
applies to layout and behaviour.

No `tools` folder in the project? The tools come with these skills: go up from this skill's base directory to the
first folder that holds both `template` and `tools`, and run them from there by full path, in the project's folder.

## Method

1. **List what the player needs to know, by moment.** Constantly: at most three things. On request: everything else.
2. **Sketch in the engine** with plain frames, at 667 x 375, before any styling. If it does not work there, it does not
   work.
3. **Choose a direction** that belongs to this world (below), and write it as tokens.
4. **Build** with constraints and scale, wired to replicated state.
5. **Add behaviour**: open, close, press, wait, fail, empty.
6. **Check** with `tools/studio/ui-audit.luau` and a screenshot on each screen size, with each kind of input.

## Layout

- The lower left belongs to the thumbstick and the lower right to the jump button. Put main actions beside the jump
  button's area or bottom centre, status at the top, and nothing important in the middle.
- Touch targets: at least 44 pixels, better 56, with 8 between them. Text: at least 14, body 16 to 18.
- Leave `ScreenGui.ScreenInsets` at `CoreUISafeInsets`, so notches and Roblox's own buttons are avoided. Use other
  settings only for backgrounds.
- Size with scale plus limits: `UISizeConstraint` for minimum and maximum, `UIAspectRatioConstraint` for shape, and
  `UIListLayout` with flex for rows. Pure offset breaks on tablets, and pure scale gives tiny phone buttons.
- One modal screen at a time. Opening one closes the other. Always show a close button, and close on the same key that
  opened it.
- Allow for text 40% longer than English, and set `AutoLocalize`.

## Avoiding the generic look

The default Roblox look is bright gradients, thick black outlines, a column of square icon buttons on each side, and
red dots everywhere. Players have seen it a thousand times.

- Take shapes and materials from the world: a harbour game might use painted signs, rope and ledger paper.
- Choose one accent colour, for the one thing you want pressed. Two typefaces at most, from `Font`.
- Give things different weights. If all buttons are equal, no button is important.
- Show icons with a word until the player has used them. An icon alone is a guess.
- Put information in the world when it belongs to a place: a sign, a meter on the machine, a `BillboardGui`.

Keep colours, sizes and timing in `Theme`, or in a `StyleSheet` with tokens. See
[references/building.md](references/building.md).

## Behaviour

- Respond to a press within one frame: scale, colour or sound, before the server answers. If the server refuses, say why
  next to the button.
- Movement explains where something came from and went. 0.1 to 0.2 seconds for small things, up to 0.35 for screens.
  Nothing that blocks the player from pressing again.
- Respect `GuiService.ReducedMotionEnabled`.
- Design every state: empty, loading, one item, two hundred items, cannot afford, locked, error.
- Notifications: one at a time, away from the thumbs, gone by themselves. Merge repeats: "+5 shells x3".
- Numbers: 1,250, then 12.5K. Show the change (+50), not only the total.

## Input

Use the Input Action System: one `InputAction` per thing a player can do, with a binding for each device, including the
on-screen button through `UIButton`. Game code listens to the action and never asks which device it was.

- Show the hint for the device in use: `UserInputService.PreferredInput`, and update it when that changes.
- Gamepad: set `GuiService.SelectedObject` when a menu opens, make every button reachable, B closes.
- Do not take over Roblox's own keys (chat, menu, camera, movement).

## Finished means

- The audit is clean and a screenshot looks right on a small phone, a phone with a notch, a tablet and a desktop.
- Every action works with touch, keyboard and gamepad.
- A person who has never seen the game can say what each thing on the screen does.
- Contrast is at least 4.5 to 1 for text, and colour is never the only signal.
- Nothing here decides an outcome. The interface shows server state and sends requests.
