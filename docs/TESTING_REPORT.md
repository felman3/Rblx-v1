# Testing report

30 December 2026. Two places were used: a Linux cloud container, and a fresh Windows machine from GitHub Actions. **Neither has Roblox Studio, and
the owner's own PC was not reachable.**

- **VERIFIED**: it was run and gave the right result.
- **FAILED**: it was run and went wrong.
- **UNVERIFIED**: it could not be run here.
- **REQUIRES OWNER ACTION**: only a person at the PC can start it.

## Summary

| Area | State |
| --- | --- |
| Tools on Windows | VERIFIED on a fresh Windows machine. On the owner's PC: REQUIRES OWNER ACTION |
| Tools in the cloud | VERIFIED |
| 15 skills | VERIFIED: checked, and loaded from the owner's Claude account |
| Workflow, from a new game to a report | VERIFIED up to the gate. The Studio half is UNVERIFIED |
| Studio connection and every Studio test | REQUIRES OWNER ACTION |
| FAILED now | Nothing |

## Studio

Nothing here has been run. The steps and the expected results are in [STUDIO_SETUP.md](STUDIO_SETUP.md), "The Studio test".

| Test | State |
| --- | --- |
| Studio discovery | REQUIRES OWNER ACTION |
| Workspace inspection | REQUIRES OWNER ACTION |
| Create and change instances | REQUIRES OWNER ACTION |
| Create, read, edit and delete a script | REQUIRES OWNER ACTION |
| Run code | REQUIRES OWNER ACTION |
| Start and stop a play test | REQUIRES OWNER ACTION |
| Console | REQUIRES OWNER ACTION |
| Screenshot | REQUIRES OWNER ACTION |
| Starter game | The file builds (VERIFIED). Opening and playing it: REQUIRES OWNER ACTION |
| Real player input | REQUIRES OWNER ACTION |
| Several players | REQUIRES OWNER ACTION |
| Performance snapshot | REQUIRES OWNER ACTION |
| Interface audit | Its rules are VERIFIED on an invented screen. In Studio: REQUIRES OWNER ACTION |
| Rojo live sync | REQUIRES OWNER ACTION |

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

| Also tried on Windows | State |
| --- | --- |
| Running the setup a second time changes nothing in the repository | VERIFIED |
| The report recognises one connection, a duplicate, and a user name with a space | VERIFIED with stand-in files |
| New game in a folder with spaces in its name | VERIFIED: 8 of 8 |
| Sound tools | VERIFIED: 11 files |
| `claude mcp add` from PowerShell 5.1, PowerShell 7 and Command Prompt | VERIFIED: the setting is saved for all folders |
| Studio's start command | VERIFIED with a stand-in for Studio's file. Fails with a space in the user name; see below |
| Installing Rojo's Studio plugin | UNVERIFIED: needs Studio |
| Blender on Windows | UNVERIFIED |

## The workflow, in a temporary game

| Step | State and evidence |
| --- | --- |
| 1. Create a game from the template | VERIFIED: 8 of 8, on Linux and Windows |
| 2. Open the project | VERIFIED in files. In Studio: REQUIRES OWNER ACTION |
| 3. Find and use the skills | VERIFIED: the session listed all 15 from the account plugin, and opened one |
| 4. Build a feature | VERIFIED: buying a lantern with embers. A remote, a service, saved data with a migration, messages, four tests |
| 5. Check the scripts | VERIFIED: 8 of 8, 49 tests |
| 6. Test the game | Rules, saving and cheating attempts VERIFIED against the stand-in server. Playing it: REQUIRES OWNER ACTION |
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
| `lune run tools/selftest` | 81 of 81 |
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

## Not tested, besides Studio

- Real data stores, real purchases, teleports, and speed on a phone.
- Importing the example model into Studio.
- Whether the cloud environment `rblx-v1` prepares a new session by itself. Its commands were run by hand and worked.
- Blender's connector for Claude, and Roblox's Blender plugin.
