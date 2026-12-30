# Skills

Fifteen skills in `.claude/skills/`. Claude picks them by their descriptions; you can also name one, such as
`/roblox-world-designer`. In other projects they come with the `roblox-dev` plugin, as `/roblox-dev:roblox-world-designer`.

Start with **roblox-dev-manager**. It plans the work and brings in the others.

| Skill | Owns | Does not do |
| --- | --- | --- |
| `roblox-dev-manager` | Planning, priorities, the 14-step workflow, evidence, handoffs | Specialist work |
| `roblox-game-architect` | Systems, authority, replication, places, dependencies | Code details |
| `roblox-luau-engineer` | Luau, remotes, saving, purchase code, debugging | Deciding what to build |
| `roblox-security-engineer` | Exploits, anti-cheat, third-party assets, secrets | General code review |
| `roblox-test-engineer` | Proving that things work, reproducing bugs | Fixing them |
| `roblox-performance-engineer` | Profiling, budgets, streaming, memory | Optimising without a measurement |
| `roblox-studio-operator` | Working inside a running Studio | Work in files |
| `roblox-gameplay-designer` | Loops, decisions, first ten minutes, originality | Prices |
| `roblox-economy-designer` | Prices, rewards, odds, long-term pace | Robux offers |
| `roblox-liveops-monetization` | Robux offers, policy, analytics, events, releases | Code that grants purchases |
| `roblox-interface-designer` | HUD, menus, controls, phones | Deciding results |
| `roblox-world-designer` | Maps, terrain, light, procedural generation | Making meshes |
| `roblox-animation-engineer` | Movement, animation, rigs, IK | Deciding whether a hit counts |
| `roblox-audio-designer` | Effects, music, 3D sound, mixing | |
| `roblox-asset-pipeline` | Meshes, textures, icons, import | Level layout |

You asked for ten. Five more were added because no other skill covers their work: security, driving Studio, audio, making assets, and live
operations with monetisation. Networking and saving are references inside the Luau skill, and procedural generation inside the world skill,
because they are never needed alone.

## References

| Skill | File |
| --- | --- |
| Architect | `multiplayer-patterns.md`: rounds, lobbies, cross-server state |
| Luau engineer | `networking.md`, `data-and-purchases.md` |
| Test engineer | `checklists.md` |
| Studio operator | `connection.md` |
| Interface designer | `building.md`: style sheets, lists, icons |
| World designer | `procedural.md` |
| Animation engineer | `rigs-and-procedural.md` |
| Asset pipeline | `import-problems.md` |

## With your older skills

An account may also have older general skills (`roblox-game-engineer`, `roblox-studio-builder`, `roblox-qa-engineer`,
`autonomous-game-developer`). They were not changed, and the names do not collide. Where they overlap, the new ones take precedence. A skill
made for one game wins for that game.

## Changing a skill

Edit it, then run `lune run tools/check-skills`. It checks the header, every file and skill mentioned, each engine member named, and type-checks the
code examples against Roblox's API.
