# Bachur Run

A premium, fully offline 3D Jewish-themed endless runner built with Godot 4.7.2 and GDScript.

- Three-lane running with jump, slide and lane dodging
- 14 original playable bochurim (Litvish, Chasidish, Sephardi, Yerushalmi and more)
- Rabbis chase the player; Mitzvah Tanks and other obstacles move across lanes
- Four neighborhoods: Crown Heights, Boro Park, Lakewood and Jerusalem
- Gold coins, music records, prizes, power-ups, character shop, outfits, upgrades
- Opposite-direction buses: jump onto a moving bus and ride it for 2x score
- Near-miss combo multiplier and on-bus bonus
- Missions, achievements, daily rewards, personal records and holiday events
- Animated splash, original logo, app icons, original synthesized music and SFX
- Optional GitHub Releases update checker; everything else works with no internet

Package ID: `com.fredsystems.bachurrun`

## Run locally

```bash
# Godot 4.7.2 (GL Compatibility renderer)
godot --headless --path . --editor --quit
godot --path .
```

Headless tests:

```bash
godot --headless --path . --script res://game/tests/test_core.gd
```

## Android build

The release script builds, signs, verifies, tags and publishes a release. It never stores
passwords in the repository; it reads them from `~/.bachurrun/secure/keystore.env`.

```bash
GODOT_BIN=/path/to/godot ./scripts/release.sh
```

The first release was built with `--no-bump`; every later run bumps the patch version and
version code by exactly one (`v1.0.1` → code `10001`, etc.).

See [SIGNING_BACKUP.md](SIGNING_BACKUP.md) and [BUILD_AND_TEST_REPORT.md](BUILD_AND_TEST_REPORT.md).

## Architecture

- `game/autoload/` — save state, audio, scene routing and update checking
- `game/models/` — character/world data, procedural low-poly geometry builder, mesh factory, track
- `game/game/` — player controller, runner loop, HUD
- `game/ui/` — splash, menus, shop, missions, achievements, settings
- `game/tests/` — headless test suite
- `tools/` — deterministic original art/audio generators and APK verifier
- `scripts/release.sh` — reproducible signed release pipeline

All 3D assets are generated at runtime from low-poly procedural meshes (one draw call per
object), so the project has no external asset dependency and stays small on device.

## Controls

Swipe left/right to change lanes, swipe up or tap center to jump, swipe down to slide. Time a jump to land on a passing bus and run along its roof.
Keyboard: arrows/WASD to move, Space/Up to jump, Down to slide, Esc/P to pause.

## Low-end optimization

- GL Compatibility renderer (GLES) for older Android devices
- Graphics setting: Low (30 FPS) / Medium (45 FPS) / High (60 FPS)
- Low default profile, compact 480x854 portrait layout, 20+ px fonts and 44+ px buttons
- Pooled/recycled track objects, bounded entity count, vertex-coloured untextured meshes
- Compressed PNG art and 22 kHz mono audio

## Privacy

No accounts, advertising, analytics, cloud saves or mandatory network access. The only
network feature is the optional update check in Settings.
