# Testing report

30 December 2026, in a Linux cloud container without Roblox Studio.

## The eleven checks that were asked for

| # | Check | Result |
| --- | --- | --- |
| 1 | Studio MCP connection | UNVERIFIED. Studio runs on the owner's PC, and no computer was connected to the session |
| 2 | Inspect a real Studio project | Partly. A real place **file** was read without Studio (71 instances, 59 scripts). Inspecting an open project in Studio is UNVERIFIED |
| 3 | Read an existing script | Partly. Scripts were read from that file. Through Studio: UNVERIFIED |
| 4 | Create a temporary test script in Studio | UNVERIFIED |
| 5 | Change a test instance in Studio | UNVERIFIED |
| 6 | Run a safe Studio test | UNVERIFIED |
| 7 | Read Studio's output and errors | UNVERIFIED |
| 8 | Development toolchain | Passed |
| 9 | Skills found and usable | Passed |
| 10 | Git | Passed: commit and push |
| 11 | Existing projects unaffected | Passed: no changed files in either; the existing game's own 218 tests pass in a copy |

## What passed

| Test | Command | Result |
| --- | --- | --- |
| Starter game | `lune run tools/check template` | 8 of 8 checks, 45 tests |
| Stability of those tests | repeated 40 times | 40 of 40 passed |
| The tools | `lune run tools/selftest` | 75 of 75 |
| The skills | `lune run tools/check-skills` | 15 skills, 56 file references, 35 engine members, 10 code examples, no problems |
| The skill checker itself | 8 planted mistakes | All 8 caught |
| The linter and type checker | code with planted mistakes | All caught |
| Skills in Claude | the session's own skill list; one opened | All 15 listed, opens correctly |
| Skills as a plugin | installed into an empty configuration | Installed, with its tools |
| New game | `lune run tools/new-game "Tide Keepers" folder` | The new game passes 8 of 8 |
| Blender tools | `tools/blender/selftest.py` | Passed; the example model was exported, read back and looked at |
| Sound tools | `tools/audio/sfx.py all` | 11 sounds, right format and level. Nobody has listened to them yet |
| Fresh copy from GitHub | cloned, set up from nothing, all three checks, new game, plugin installed from GitHub | All passed |
| Wally | installed `sleitnick/signal` in a scratch folder | Passed, after `api.wally.run` was allowed |
| Offline documentation | sync, search, class, page | Passed |
| Cloud setup | `tools/setup-cloud.sh`, twice, and with a wrong checksum | Installs, repeats safely, and stops on a wrong checksum |

## What failed, and what was done

| Problem found | Fix |
| --- | --- |
| During a data store outage, a player would have waited for ever: a custom cancel function switches off ProfileStore's own time limit | A limit of our own (60 seconds), with a test |
| One test failed about one time in three, because two timers raced | The test now controls the order. Then 40 of 40 |
| The linter could not download its Roblox definitions behind a proxy | They are built from the published API |
| An audio skill named a property that does not exist (the guide uses a different label from the API) | Corrected. The skill checker found it |
| The security scan reported errors in games that have their own networking | Now advice to check by hand |
| Pass ownership check would have been wrong for free trials, new in December 2026 | Skills corrected, and the scan warns about it |

## Not yet tested

Everything here needs Studio, a real device or the owner's account. The steps are in [STUDIO_SETUP.md](STUDIO_SETUP.md), part 3.

- Checks 1 to 7 above.
- All six scripts in `tools/studio/`. They pass type checking against Roblox's API, but have never run.
- The starter game being played: physics, input, prompts, interface, several players. This is why its features are marked `built` and not `verified`.
- Rojo live sync and Rojo's Studio plugin.
- Importing the example model into Studio.
- Real data stores, real purchases, teleports, and speed on a phone.
- The tools on Windows. They were written for it, but only run on Linux.
- Whether the cloud environment `rblx-v1` prepares a new session by itself. Its commands were run by hand and worked.
- Blender's connector for Claude, and Roblox's Blender plugin.
