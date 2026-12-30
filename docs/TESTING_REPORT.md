# Testing report

30 December 2026. Three places were used: a Linux cloud container, a fresh Windows machine from GitHub Actions, and **the owner's own PC, with
Roblox Studio 0.751**.

- **VERIFIED**: it was run and gave the right result.
- **FAILED**: it was run and went wrong.
- **UNVERIFIED**: it was not run, or could not be.

## Summary

| Area | State |
| --- | --- |
| Tools on Windows | VERIFIED on a fresh Windows machine and on the owner's PC |
| Tools in the cloud | VERIFIED |
| 15 skills | VERIFIED: checked, and loaded from the owner's Claude account |
| Workflow, from a new game to a report | VERIFIED up to the gate in a temporary game. The Studio half was run on the starter game only |
| Studio connection and the 14 Studio tests | VERIFIED. Two failed at first (12 and 13) and passed after a fix |
| Real phone, real saving, real purchases | UNVERIFIED |
| FAILED now | Nothing |

## Studio

Run on the owner's PC through Studio's own MCP server, in an empty Baseplate (1 to 6) and in the starter game built from this repository (7 to
14). Nothing was published or uploaded, and saving stayed in memory. The steps are in [STUDIO_SETUP.md](STUDIO_SETUP.md), "The Studio test".

| # | Test | State | What happened |
| --- | --- | --- | --- |
| 1 | Studio discovery | VERIFIED | One Studio, on its start page. Claude opened the Baseplate template: editing, unpublished, empty |
| 2 | Workspace inspection | VERIFIED | Baseplate, SpawnLocation, Camera and Terrain |
| 3 | Create, change, run, clean up | VERIFIED | Six of six `true`. The guide said seven; corrected |
| 4 | Create, read and edit a script | VERIFIED | The changed word was read back |
| 5 | Play test, console, screenshot, stop | VERIFIED | The changed word was printed. The first picture came before the character; the second shows it |
| 6 | Delete the script | VERIFIED | Two searches find nothing |
| 7 | Open the starter game | VERIFIED | Found by name. The owner's double-click had not reached Studio, so the file was opened from their terminal |
| 8 | Census | VERIFIED | Valid JSON, streaming on, no warnings. It exposed the lighting problem below |
| 9 | Play as a player | VERIFIED | Walked to the beacon, then 17 real key presses and one real click: it lit, 0 to 60 embers, with a notice. No errors or warnings on client or server |
| 10 | Try from far away | VERIFIED | From 72 studs: "Move closer to the beacon", and nothing gained |
| 11 | Interface audit | VERIFIED | No problems on desktop or on a simulated Samsung Galaxy A06. A tap on the simulated phone works. Phone repeated after the fixes |
| 12 | Performance snapshot | FAILED, then VERIFIED | Render times were given in seconds and called milliseconds. After the fix: 12 draw calls, 11,655 triangles, 16.7 ms a frame, 7 to 9 ms CPU, under 1 ms GPU, nothing over budget |
| 13 | Several players | FAILED, then VERIFIED | First run: two of four `false`, because the script stopped waiting just before the players joined. After the fix: four of four `true`, with no messages from the game's scripts except the one below |
| 14 | Rojo live sync | VERIFIED | The owner pressed Connect. A changed comment appeared in Studio at once and went away when undone; the file is unchanged in Git |

The only message from the game was ProfileStore's note that nothing will be saved, which is right for an unpublished place.

After the lighting and chat fixes, the game was opened again and 9 (five key presses), 11 (phone), 12, 13 and 14 were run on the new version. 10 and the
desktop half of 11 were not repeated.

## Windows

A clean Windows Server machine, with the PowerShell 5.1 that every PC has. The runs are public under
[Actions](https://github.com/felman3/Rblx-v1/actions), and repeat after every push.

```text
VERIFIED     Git: git version 2.56.1.windows.2
VERIFIED     Rokit: rokit 1.2.0
VERIFIED     rojo: Rojo 7.8.1
VERIFIED     lune: lune 0.11.2
VERIFIED     selene: selene 0.33.0
VERIFIED     stylua: stylua 2.7.0
VERIFIED     luau-lsp: 1.71.0
VERIFIED     wally: wally 0.3.2
VERIFIED     Starter game: 8 of 8 checks passed in 1.9s
VERIFIED     Tools: 81 passed, 0 failed
VERIFIED     Skills: 15 skills, 56 file references, 35 engine members, 10 code examples: all good
```

On the owner's PC the same command gave the same result: 0 failed, nothing left to do. It also found Studio, one connection in Claude's settings,
and Blender 5.2.2, and installed Rojo's plugin. No Claude setting was changed. The tools have 94 tests since the fixes below; both reports were
made with 81.

| Also tried on Windows | State |
| --- | --- |
| Running the setup a second time changes nothing in the repository | VERIFIED |
| The report recognises one connection, a duplicate, and a user name with a space | VERIFIED with stand-in files |
| New game in a folder with spaces in its name | VERIFIED: 8 of 8 |
| Sound tools | VERIFIED: 11 files |
| `claude mcp add` from PowerShell 5.1, PowerShell 7 and Command Prompt | VERIFIED: the setting is saved for all folders |
| Studio's start command | VERIFIED with a stand-in for Studio's file. Fails with a space in the user name; see below |
| Installing Rojo's Studio plugin | VERIFIED on the owner's PC: Studio loaded version 7.8.1, the same as the tool |
| Blender on Windows | Found on the owner's PC. The model tools were not run there: UNVERIFIED |

## The workflow, in a temporary game

| Step | State and evidence |
| --- | --- |
| 1. Create a game from the template | VERIFIED: 8 of 8, on Linux and Windows |
| 2. Open the project | VERIFIED in files. In Studio: VERIFIED with the starter game, not with this one |
| 3. Find and use the skills | VERIFIED: the session listed all 15 from the account plugin, and opened one |
| 4. Build a feature | VERIFIED: buying a lantern with embers. A remote, a service, saved data with a migration, messages, four tests |
| 5. Check the scripts | VERIFIED: 8 of 8, 49 tests |
| 6. Test the game | Rules, saving and cheating attempts VERIFIED against the stand-in server. Playing it in Studio: VERIFIED with the starter game, not with this one |
| 7. Find errors | VERIFIED: six planted mistakes, all caught (below) |
| 8. Report | VERIFIED: the feature list refused `verified` without evidence, and accepted `built` |

| Planted mistake | Caught by |
| --- | --- |
| New save version without a migration | Tests |
| Missing price check | Tests |
| Misspelled saved field | Types and tests |
| Remote without checks | Security scan |
| Webhook address in the code | Security scan |
| "Verified" without evidence | Feature list |

## Tools and skills in the cloud

| Test | Result |
| --- | --- |
| `lune run tools/check template` | 8 of 8, 45 tests; the tests repeated 40 times without a failure |
| `lune run tools/selftest` | 81 of 81. On the owner's PC, with the new checks: 94 of 94 |
| `lune run tools/check-skills` | 15 skills, 56 file references, 35 engine members, 10 code examples; 8 planted mistakes all caught |
| All skills and references read for contradictions, overlaps and gaps | One owner for each subject, no contradictions; two problems fixed (below) |
| The plugin's tools used from a project that has none | Security scan, documentation and economy simulator work |
| Blender tools (`tools/blender/selftest.py`) | Passed; the example model was exported, read back and looked at |
| Sound tools | 11 sounds, right format and level. **Nobody has listened to them** |
| Fresh copy from GitHub, set up from nothing | All passed, and the plugin installed from GitHub |
| Wally | Installed `sleitnick/signal` |
| Offline documentation; cloud setup, twice and with a wrong checksum | Passed |
| Existing projects | No changed files; the existing game's own 218 tests pass in a copy |

## What failed, and what was done

| Problem found | Fix |
| --- | --- |
| **Studio changed the starter game's lighting when it opened the file**: `Soft` instead of `Realistic`, brighter, with two added effects. The beacon's glow was hard to see. Found by test 8 | The project file carries the two settings that Studio itself writes. Each was also tried alone, and was not enough. Opened again with both: `Realistic`, nothing added |
| **The starter game used Roblox's old chat**, which covered part of the beacon panel. Found by test 9 | The project file asks for the current chat |
| **The performance snapshot showed render times of almost zero**: Studio gives seconds. Found by test 12 | Converted to milliseconds |
| The snapshot called a smooth game too slow in 5 of 8 measurements, because its limit was exactly 16.67 ms | The limit is 17.5 ms |
| **The multiplayer test gave up after 15 seconds**, before the players had loaded on a busy PC. Found by test 13 | It waits up to 90 seconds |
| Two of its four checks proved nothing: one passed with nobody there, the other could be reached by one player | Both need every player now |
| The security scan warned about one of those lighting settings in every new game | It accepts the value that Studio uses now, and still reports the old ones |
| None of these had a check of its own | Thirteen new checks in `tools/selftest`. The old files fail ten of them; the other three show that good cases still pass |
| **The skill check failed on every normal computer.** It needed a file that was only fetched behind a firewall. Found by the first Windows run | It fetches what it needs |
| **Studio's documented start command fails if the Windows user name contains a space** | The guide uses the full path, and the setup script warns |
| The connection command connected one folder only | `--scope user` |
| The interface audit missed elements up to a top bar's height below the screen, and accepted text smaller than the design skill allows | Fixed, with six tests that fail on the old code |
| Eleven skills named tools without saying where they are, for projects not made from the template | Each says so now |
| The guide said that a cloud session can reach Studio through Remote Control. It shares files and commands, not Studio's connection | Corrected |
| New games could not be made from the packaged plugin | Fixed |
| During a data store outage, a player would have waited for ever: a custom cancel function switches off ProfileStore's own time limit | A limit of our own (60 seconds), with a test |
| One test failed about one time in three, because two timers raced | The test now controls the order. Then 40 of 40 |
| The linter could not download its Roblox definitions behind a proxy | They are built from the published API |
| An audio skill named a property that does not exist | Corrected. The skill checker found it |
| The security scan reported errors in games that have their own networking | Now advice to check by hand |
| Pass ownership check would have been wrong for free trials, new in December 2026 | Skills corrected, and the scan warns about it |

## Not tested

- Real data stores, real purchases, teleports, and anything on a real phone.
- A gamepad, a tablet, and a phone with a notch.
- More than two players, leaving and rejoining, and a player who joins late.
- Importing the example model into Studio.
- Whether the cloud environment `rblx-v1` prepares a new session by itself. Its commands were run by hand and worked.
- Blender's connector for Claude, and Roblox's Blender plugin.
