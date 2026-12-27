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
tools/shots.sh       # full play-through screenshots into screenshots/ (Xvfb)
tools/export.sh      # debug + release APK and Linux build into build/
```

All art, the bitmap font and all sound effects are generated, nothing is hand-drawn or downloaded:

```bash
python3 tools/make_sprites.py   # assets/sprites (PIL)
python3 tools/make_font.py      # assets/fonts (5x7 bitmap font, BMFont format)
python3 tools/make_audio.py     # assets/audio (pure-Python WAV synthesis)
```

## Layout

```
scripts/rules.gd       the whole design brief as constants and pure functions
scripts/main.gd        game loop: state machine, spawning, collision resolution
scripts/entity.gd      raindrop / storm drop / moth / firefly behaviour
scripts/campfire.gd    flame animation, fuel ring, extinguish
scripts/bot.gd         naive auto-player used by tests and screenshots
scripts/save_data.gd   autoload: best score and mute flag (user://emberguard.cfg)
scripts/audio.gd       autoload: pooled sound effects and looping ambience
tools/                 generators, test / screenshot / export scripts
tests/test_runner.gd   in-game test node spawned by `-- --autotest`
```

## Android release signing

The release preset signs with `~/.android/emberguard-release.keystore` (alias `emberguard`). Replace the keystore and the three `keystore/release*` fields in `export_presets.cfg` before publishing.
