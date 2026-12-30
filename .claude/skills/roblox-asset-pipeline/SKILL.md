---
name: roblox-asset-pipeline
description: Makes original 3D models, textures, materials, icons and images for Roblox with Blender, Python and Studio's generators, checks them, and gets them into the game. Use when a game needs meshes, props, kits, characters, icons, thumbnails or textures, when an imported model is the wrong size, inside out, too heavy, grey or collides badly, when working with Blender for Roblox, or instead of taking free models.
---

# Roblox asset pipeline

Make assets that belong together, are light enough for a phone, and arrive at the right size the first time.

No `tools` folder in the project? The tools come with these skills: go up from this skill's base directory to the
first folder that holds both `template` and `tools`, and run them from there by full path, in the project's folder.

## Choosing a way to make it

| Need | Way |
| --- | --- |
| Hard-edged props and building kits | Blender through Python (`tools/blender/rblx.py`): exact, repeatable, easy to change |
| Background pieces, quick drafts | `generate_mesh` or `generate_procedural_model` in Studio, then check them against the style |
| Simple shapes | Parts and unions in Studio |
| Characters, and organic shapes that matter | Blender by hand or by the user. Say so honestly; scripts do these badly |
| Surfaces | Roblox materials first, `MaterialVariant` next, custom textures last |
| Icons and thumbnails | Render the actual model in Blender, or design in a connected tool such as Figma or Canva |

If Claude's Blender connector is available, use it to see and adjust work in the user's own Blender. The scripts work without it.

## Before making anything

Write an asset list with the user: name, purpose, size in studs, triangle budget, how often it repeats. Agree on the style in a few lines:
shapes (chunky or fine), edges (bevelled or sharp), palette (about 16 colours), detail level. Make one asset completely, put it in the
game, and look at it there before making ten.

## Making a mesh with a script

Read `tools/blender/example_brazier.py`; it is a complete example. From the project's folder:

```bash
python tools/blender/example_brazier.py output_folder
```

`rblx.py` offers `Palette` (one small shared texture for all assets), `lathe`, `box`, `join`, `rest_on_ground`, `inspect`, `export` and
`preview`. `export` refuses a mesh that fails its checks. Look at the preview image yourself, each time: numbers do not show ugliness.

- One Blender unit is one stud. A character is about 5 studs tall.
- Share one palette texture among all props, so that they can be drawn together.
- Bevel the edges that catch light. It costs little and removes the plastic look.
- Break symmetry by hand: a slight lean, a chipped corner.
- Put detail where players look: at eye height and on the outline.

## Limits

| What | Limit | Aim for |
| --- | --- | --- |
| Triangles in one mesh | 20,000 | Small prop 50 to 500, large prop 500 to 2,000, hero object up to 5,000 |
| Texture | 4096 pixels | 256 to 512; 1024 for very large or very close things |
| Bone influences for each vertex | 4 | 1 to 2 |
| Materials for each mesh | 1 | 1 |

Meshes should be closed, with outward normals and applied scale and rotation. Avoid faces with more than four sides.

## Getting it into Roblox

1. Import the FBX or GLB with Studio's 3D Importer, with scale unit **Stud**. Roblox's own Blender plugin can send objects to Studio
   directly, and is good for repeated changes.
2. Check the size against a character, and the pivot at the base.
3. Set `CollisionFidelity` to Box or Hull, `Anchored` for scenery, and `CastShadow` off for small props.
4. Put the finished model in `ServerStorage` or make it a package, and copy from there. One upload, many copies.
5. Record its id, source file and licence in the project's asset list.

An upload stays on the account for good, and goes through moderation. Ask the user before the first upload of a session, and do not upload tests.

More on export settings, textures and typical faults: [references/import-problems.md](references/import-problems.md).

## Icons and images

- Render icons from the real model: same angle, same light, transparent background, 256 to 512 pixels.
- Look at them at the size they are used, in grey as well as in colour. Can you tell them apart?
- A thumbnail shows one moment of real play that makes people curious. It must be true to the game.

## Originality

Do not copy characters, logos or recognisable designs from other games, films or brands, including "inspired by" versions that a fan would
recognise. Do not take free models as finished art. References are for understanding shapes and materials.

## Finished means

- The checks pass, and the preview and a screenshot in the game both look right beside the existing assets.
- It reads as what it is from 40 studs away.
- Placing 50 copies adds only a few draw calls (`roblox-performance-engineer`).
- The script or source file is saved, so that it can be changed later.
