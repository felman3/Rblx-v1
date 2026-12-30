# Building interfaces

## Code or Studio?

| Case | Choose |
| --- | --- |
| A few screens, mostly drawn by hand | Instances in `StarterGui` in the place, found by name from code |
| Lists and screens made from data | Plain Luau functions that create instances, as in the template's `Hud` |
| Many screens with a lot of changing state | React-lua, Fusion or Vide. One for the whole project |

Whichever you choose, separate drawing from deciding: `Hud:setEmbers(12)` rather than a HUD that listens to remotes.
That makes a screen testable with invented data.

## Styling with style sheets

A `StyleSheet` holds rules, much like CSS. A `StyleLink` applies it to a part of the interface. Tokens are attributes on a
sheet, and rules refer to them with `$`.

```luau
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local sheet = Instance.new("StyleSheet")
sheet.Name = "GameStyle"
sheet:SetAttribute("Accent", Color3.fromRGB(255, 178, 92))
sheet.Parent = ReplicatedStorage

local primary = Instance.new("StyleRule")
primary.Selector = "TextButton.primary" -- buttons with the CollectionService tag "primary"
primary:SetProperties({ BackgroundColor3 = "$Accent", TextSize = 20 })
primary.Parent = sheet

local function applyStyle(screen: ScreenGui)
	local link = Instance.new("StyleLink")
	link.StyleSheet = sheet
	link.Parent = screen
end

return applyStyle
```

`#Name` matches by name, `.tag` by tag, `:Hover` and `:Press` by state, and `::UICorner` adds a helper object. A property set
directly on an instance wins over a rule. Look up current details with `lune run tools/rbxdocs page ui/styling/index`.

## Long lists

Two hundred cards with viewports and gradients will stall a phone. Create only the rows that are visible and reuse them
while scrolling, and prefer pre-rendered images to `ViewportFrame`. For most inventories, pages or categories remove the
problem.

## Changing state

- Replicate state with attributes, or one event per player with a full snapshot at the start. Draw from that state each
  time, instead of adding and subtracting on the client.
- Create a screen's connections in a `Cleaner` when it opens, and clean when it closes.
- `ResetOnSpawn = false` on anything that should survive death.

## Images and icons

- Draw icons in one style: same line weight, same corner, same light. Test them at the size they are shown.
- 256 pixels square is enough for almost any icon. Combine small ones into one sheet, and use `ImageRectOffset`.
- Use 9-slice (`ScaleType.Slice`) for panels, so that corners do not stretch.
- An icon can be rendered from the item's own model with the Blender tools. That keeps the shop and the world consistent.
