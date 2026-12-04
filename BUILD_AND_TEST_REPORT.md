# Build and test report — Bachur Run v1.0.4

Build date: 2026-12-04
Engine: Godot 4.7.2-stable (arm64 Linux), GL Compatibility renderer
Repository: https://github.com/Fred-Systems/BachurRun
Release: https://github.com/Fred-Systems/BachurRun/releases/tag/v1.0.4

## What changed in v1.0.4

- Settings and every list screen are anchored, scrollable layouts; the update dialog is now a
  viewport-sized scroll view so long release notes and buttons cannot be cut off. Splash also
  uses a scroll container and clamped logo width.
- Three separate records are tracked and displayed (Main Menu and Game Over): best distance,
  best score and most coins collected in one round.
- Bus riding rules fixed: lane changes while riding either transfer to an adjacent bus/train
  running side by side or dismount and fall; jumping/sliding dismounts. Ziplines were added:
  jump to grab the cable, glide above hazards for 5 seconds with a 1.5x score bonus, then drop.
- Trains were added: jump aboard, ride, and be carried to the next neighborhood with a distance
  bonus and scenery change.
- Scenery now cycles with distance: city streets, bridge railings/supports, lit tunnels, and
  gentle winding-road camera drift. Reduced normal-map strength, texture tiling and speed-line
  intensity to remove shimmer/buzz.
- Voice cues are on by default (Settings → VOICE CUES): nine formant-synthesized prompts with
  on-screen subtitles, including a rougher, lower "rabbi" voice when the chaser closes in.
  These are original synthesized vocalizations, not recorded speech.

## Deliverables

- Signed APKs v1.0.0 through v1.0.4 in `release/`
- Full Godot source, original art/audio/texture/signage/voice generators
- `scripts/release.sh` automatic release pipeline; same permanent signing key throughout

## APK verification (v1.0.4)

| Check | Result |
| --- | --- |
| Package ID `com.fredsystems.bachurrun` | PASS |
| Version `1.0.4` / code `10004` | PASS |
| Certificate SHA-256 `510D1D…CB99023C` (unchanged) | PASS |
| apksigner v2 + v3 | PASS |
| ZIP integrity and `.so` alignment | PASS |
| Voice cues, signage and scenery assets bundled | PASS |
| SHA-256 | `8b310ebca14349ee18f71b668ccb81640dcd4a0d0fbbbdd4a002dfea083b10cf` |
| Size | 30,364,424 bytes |
| GitHub release asset digest | identical SHA-256 |

## Tests

- Core headless suite: **54/54 checks passed**, including three record stats, bridge/tunnel
  scenery, train and zipline spawning, bus landing/riding, save/load and APK parsing.
- Gameplay integration: a crash with no item ends the run (state 3); with a purchased Revive
  the run continues (state 1) and the item is consumed.
- Update checker end-to-end against live GitHub: detected v1.0.3 from a simulated old client,
  displayed notes in the new scrollable dialog, downloaded and verified checksum, package,
  version and certificate, reaching "UPDATE VERIFIED".
- All eight scene smoke tests pass; runner exercised for 300+ frames.
- `tools/verify_apk.py`: `all_passed: true`.

## Limitations

- Physical Duoqin F21 Pro testing remains outstanding (no device/adb available).
- AAB is still not produced: Godot requires a Gradle build and its cache exceeded available disk.
- Art is original Pillow-generated and 3D is original procedural geometry (no Blender/AI tools
  available). Voice cues are synthesized, not human-recorded dialogue.
