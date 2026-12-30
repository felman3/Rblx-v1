# Roblox development environment

Everything Claude needs to design, build and test Roblox games: 15 skills, a tested starter game, a
quality gate, and tools for models, sound, economy and security. It works with Roblox Studio's own
connection for Claude.

| Part | Where |
| --- | --- |
| Skills | `.claude/skills/`, listed in [docs/SKILLS_INDEX.md](docs/SKILLS_INDEX.md) |
| Starter game | `template/` |
| Tools | `tools/`, described in [tools/README.md](tools/README.md) |
| What was installed, tested, and what was not | [docs/ENVIRONMENT_REPORT.md](docs/ENVIRONMENT_REPORT.md), [docs/TESTING_REPORT.md](docs/TESTING_REPORT.md) |

## Set up your PC

Follow [docs/STUDIO_SETUP.md](docs/STUDIO_SETUP.md). You turn on one setting in Studio and paste one message into Claude on that PC.

## Start a game

```bash
lune run tools/new-game "My Game" ../my-game
```

Then open that folder in Claude Code and describe the game. The project asks for the skills by itself.

## Use the skills in a project you already have

In Claude Code:

```text
/plugin marketplace add felman3/Rblx-v1
/plugin install roblox-dev@rblx-v1
```

## Work on this environment

```bash
lune run tools/selftest             # the tools
lune run tools/check template       # the starter game
lune run tools/check-skills         # the skills
```
