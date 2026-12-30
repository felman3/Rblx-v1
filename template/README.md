# GAME_NAME

## First time

1. Install [Rokit](https://github.com/rojo-rbx/rokit), then run `rokit install` in this folder.
2. Run `rojo plugin install` once per PC to add the Rojo plugin to Studio.
3. Run `lune run tools/check`. All checks should pass.
4. Open `build/starter-place.rbxl` in Studio and save it as your own place.

## Every day

1. Open the place in Studio.
2. Run `rojo serve`, then press **Connect** in Studio's Rojo plugin.
3. Work on code here and on the world in Studio.
4. Run `lune run tools/check` before each commit.

The place ID can be pinned with `servePlaceIds` in `default.project.json`, so Rojo refuses to sync
into the wrong game.

`docs/PROJECT_STATUS.md` says where the project stands.
