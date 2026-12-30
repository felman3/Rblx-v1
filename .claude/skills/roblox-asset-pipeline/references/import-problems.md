# Export settings and import problems

## Blender export settings

| Setting | FBX |
| --- | --- |
| Path mode | Copy, with textures embedded |
| Apply scalings | FBX Unit Scale |
| Add leaf bones | Off |
| Bake animation | Off, unless exporting an animation; then one animation in each file |
| Selected objects only | On |

GLB is simpler for static props with one texture. `rblx.export` writes both.

## Problems

| In Studio | Cause | Fix |
| --- | --- | --- |
| 100 times too large or small | Units | Scale unit Stud in the importer; FBX Unit Scale in Blender |
| Lies on its side | Rotation not applied | Apply rotation and scale before exporting |
| Parts missing from some angles | Normals point inwards | Recalculate outside in Blender. `DoubleSided` hides it but costs more |
| Grey | Texture not embedded, or removed by moderation | Path mode Copy with embed; check the image's status |
| Blurred or bleeding colours | Texture too small, or no space between areas | 4 to 8 pixels of padding; palette samples in the middle of a swatch |
| Shading looks faceted or dirty | Wrong smoothing, or very long thin triangles | Mark sharp edges, tidy the topology |
| Character walks on air | Collision is a box round the entire shape | `Hull`, or an invisible simple part as the collider |
| Falls through | Collision is off, or not anchored | Check `CanCollide` and `Anchored` |
| Limbs tear when moving | More than 4 influences, or gaps in weights | Limit and normalise the weights |
| Import refused | Over 20,000 triangles, or an unsupported feature | Split or simplify it; apply modifiers |

## Textures

- `SurfaceAppearance` takes colour, normal, roughness and metalness maps. It looks best and costs most. Use it for hero objects and large
  surfaces.
- `MeshPart.TextureContent` is one colour image. With a palette, one image serves the whole game.
- `MaterialVariant` applies your own tiling material to parts and terrain. Ideal for walls and floors.
- Make textures that tile, and check them repeated 4 by 4: any stain will show as a pattern.
- Do not paint strong light and shadow into colour maps. The engine lights the scene.

## Kits

Choose a grid (4 studs) and a wall thickness, and keep to them. Pivots go in the corner or the middle of an edge, always the same. Make
straight, inner corner, outer corner, end, door and window first, then build a room before adding more. Hide seams with trim pieces.

## Without the environment's Blender

Install Blender 5.1 or later on the user's PC, and run the scripts with
`blender --background --python example_brazier.py -- output_folder`. In a container, the `bpy` package from PyPI works without a
window; see `tools/README.md`.
