# Ember Guard

A portrait mobile arcade game built in Godot 4.7. A campfire sits in the middle of a dark clearing; you orbit a hand-woven shield around it with the left and right halves of the screen (or A/D / arrow keys). Block rain, storm drops and moths, let fireflies through to feed the flame, and keep the fire alive as long as you can.

## Controls

| Action | Touch | Keyboard |
| --- | --- | --- |
| Rotate shield counter-clockwise | hold left half | `A` / `←` |
| Rotate shield clockwise | hold right half | `D` / `→` |
| Stop | hold both halves | release |
| Pause | pause button (top right) | `Esc` |
| Mute | speaker button (top left) | |

## Running

```bash
godot --path .                      # editor / run from source
./build/emberguard-linux.x86_64    # exported desktop build
adb install build/emberguard-debug.apk   # Android (arm64, minSdk 24)
```

## Development

```bash
tools/test.sh        # headless rule/simulation suite (godot -- --autotest)
tools/shots.sh       # full play-through screenshots into screenshots/ (Xvfb, menu, how-to, pause, game over)
tools/export.sh      # debug + release APK and Linux build into build/
```

## Art

Characters, campfire, shield, effects, UI, backgrounds and the logo come from the Ember Guard sprite pack (1080p canvas, every cell centred, Lilita One for the lettering). The sheets live in `assets/art/sheets/`, the layered portrait background in `assets/art/background/`; `scripts/art.gd` mirrors the pack's atlas (rows, frame counts, fps) and `scripts/sheet_anim.gd` plays any row of a sheet.

```bash
python3 tools/make_ui.py        # 9-slices the ribbon panel into dialog + tall variants (PIL)
python3 tools/make_icon.py      # app icons composed from the campfire + blaze frames (PIL)
python3 tools/make_audio.py     # assets/audio (pure-Python WAV synthesis)
tools/make_background.py        # re-renders the portrait clearing with the pit under the campfire
```

`tools/make_background.py` needs the pack's own SVG generator (`tools/sprite_pack/make_sprites.py`, patched so the portrait pit sits at 42% height like the campfire) and runs with `resvg-py`, `fonttools` and `pillow` installed, e.g. `uv run --with resvg-py --with fonttools --with pillow tools/make_background.py`.

Textures are imported with linear filtering and mipmaps (smooth art drawn at 1/3 scale); the background and the large fire/fx sheets use VRAM compression to keep mobile memory down.

## Layout

```
scripts/rules.gd       the design brief as constants and pure functions (geometry follows the art: orbit 190px at 1080 = 63px logical, shield arc measured from the shield art)
scripts/entity.gd      raindrop / storm drop / moth / firefly behaviour (body turns toward the fire, face stays upright); edge cues and the swept shield test live here
scripts/art.gd         sheet atlas definitions, frame lookup, badge cache
scripts/sheet_anim.gd  row animation for any sheet cell size
scripts/main.gd        game loop: state machine, spawning, collision resolution, effects
scripts/campfire.gd    blaze / steady / low flames by fuel, hurt, extinguish, smoke, firelight glow
scripts/fx.gd          one-shot sheet effects (splash, storm splash, moth burst, steam, catch, spark)
scripts/popup.gd       floating +N score popups built from the digit sheet
scripts/digit_row.gd   score and best rows built from the digit sheet
scripts/hud.gd         score, streak badge, fuel bar, hint arrows, mute and pause
scripts/how_to_play.gd illustrated how-to-play overlay (menu and pause)
scripts/main_menu.gd   logo, play, how-to-play, best score
scripts/bot.gd         naive auto-player used by tests and screenshots
scripts/save_data.gd   autoload: best score and mute flag (user://emberguard.cfg)
scripts/audio.gd       autoload: pooled sound effects and looping ambience
tools/                 generators, test / screenshot / export scripts
tests/test_runner.gd   in-game test node spawned by `-- --autotest`
```

## Fairness on a narrow screen

The fire is only 180px from the side edges but 269/371px from the top and bottom, so side spawns get far less run-up. Threats therefore spawn just inside the edge (so a storm's telegraph is always on screen), their speed is scaled by the visible run-up (`lane_factor`, 0.7 on the sides up to 1.0 from the bottom), and a pulsing arrow cue marks where anything enters the screen. The shield's hit arc is measured from the shield art so a drop overlapping the sprite is always blocked, and a shield that sweeps over a drop's angle within a frame still counts.

## Android release signing

The release preset signs with `~/.android/emberguard-release.keystore` (alias `emberguard`). Replace the keystore and the three `keystore/release*` fields in `export_presets.cfg` before publishing.
