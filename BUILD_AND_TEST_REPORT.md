# Build and test report — Bachur Run v1.0.2

Build date: 2026-12-03
Engine: Godot 4.7.2-stable (arm64 Linux), GL Compatibility renderer
Repository: https://github.com/Fred-Systems/BachurRun
Release: https://github.com/Fred-Systems/BachurRun/releases/tag/v1.0.2

## What changed in v1.0.2

- Textured, bevelled geometry: every mesh now carries UVs, a tiling procedural detail albedo
  and normal map, softened chamfered edges, and directional shadows on medium/high graphics.
- Characters and the rabbi chaser now face the direction of travel (away from the camera),
  with added rear coat seams, pockets, tzitzit and hair detail.
- New opposite-direction buses: they move toward the player faster than the world, and the
  player can jump onto the roof, run on it for five seconds, collect roof coins, and earn 2x
  score. Buses spawn regularly and have wheels, windows, doors, signs and lights.
- Added a near-miss combo multiplier (up to +100% score) and on-bus HUD feedback.
- Added a lightweight dust particle trail behind the runner.
- Fixed the in-app update checker: the GitHub JSON response was previously converted with
  `str()` on a byte array instead of decoding UTF-8. It now also enforces a published
  checksum, reports HTTP errors, has request timeouts and a debug state API.
- Splash logo/glow widths are now clamped to the viewport; menu top bar and all scroll views
  use anchored full-rect layouts so content is not cut off on short screens.

## Deliverables

- `release/BachurRun-v1.0.0.apk`, `v1.0.1.apk`, `v1.0.2.apk` — all signed with the same permanent key
- Full Godot source, original procedural art/audio/texture generators and generated assets
- `scripts/release.sh` — automatic bump/build/sign/verify/tag/publish pipeline
- Permanent signing key stored outside the repository (SIGNING_BACKUP.md)

## APK verification (v1.0.2)

| Check | Result |
| --- | --- |
| Package ID `com.fredsystems.bachurrun` | PASS |
| Version name `1.0.2` / version code `10002` | PASS |
| Certificate SHA-256 `510D1D…CB99023C` (unchanged) | PASS |
| apksigner v2 + v3 verification | PASS |
| ZIP integrity and `.so` alignment | PASS |
| INTERNET, VIBRATE, REQUEST_INSTALL_PACKAGES permissions | PASS |
| Detail textures and bus/character code bundled | PASS |
| SHA-256 | `ebbddd78d1b96e03c6ca579dfa3f9c3bc74d48305f76c3d5a942ec86dea3835e` |
| Size | 30,603,177 bytes |
| GitHub release asset digest | identical SHA-256 |

## Tests

- Core headless suite: **46/46 checks passed**, including character facing, vehicle and bus
  spawning, bus landing/riding, track continuity behind the camera, save/load, daily rewards,
  achievements, version comparison and APK certificate/package parsing.
- All eight scene smoke tests pass headless; runner exercised for 500 frames.
- `tools/verify_apk.py`: `all_passed: true`.
- **Update checker end-to-end (headless):** simulated a v1.0.0 client against the live GitHub
  release, parsed `v1.0.1`, showed release notes, downloaded the 29 MB APK with progress,
  verified SHA-256 digest, package ID, version name and official certificate, and reached the
  "UPDATE VERIFIED" dialog. Only the final Android install confirmation needs a device.

## Limitations

- Physical Duoqin F21 Pro testing remains outstanding (no device/adb available).
- AAB is still not produced: Godot requires a Gradle build for AAB and the build template plus
  Gradle cache exceeded available disk space.
- No Blender or AI image tool was available; art is original Pillow-generated and 3D is
  original procedural geometry. Music is original synthesized audio credited in Settings.
