# Build and test report — Bachur Run v1.0.1

Build date: 2026-12-03
Engine: Godot 4.7.2-stable (official arm64 Linux build), GL Compatibility renderer
Toolchain: OpenJDK 21, Android SDK, apksigner, permanent JKS keystore
Repository: https://github.com/Fred-Systems/BachurRun
Release: https://github.com/Fred-Systems/BachurRun/releases/tag/v1.0.1

## What changed in v1.0.1

- Fixed track gaps behind the player: ground tiles now extend behind the camera and recycle only after passing it; street props recycle on a matching cycle.
- Moved the chasing rabbi BEHIND the player, reframed the camera, and animate the chaser's limbs.
- Added frequent, detailed moving Mitzvah Tanks that change lanes, with rotating wheels, windows, lights and a gold star sign; guaranteed one every four spawn patterns.
- Speed now ramps clearly with distance AND score (14 → up to 38 units/s), with FOV push and speed-line effects.
- Rebuilt characters, buildings, shop signs, benches, lamps, trees, obstacles and collectibles with far more geometry and detail; added a second fill light and deeper fog.
- Rebuilt the animated splash with glowing logo, drifting particles and smooth transitions.
- Rebuilt menus with responsive full-screen containers and scroll views; every screen's Back button now returns to the menu and Android's Back key no longer exits the game.
- Replaced all artwork with more detailed original art, including a safe-zone adaptive launcher icon (no more cropped icon).
- Replaced all music with richer original arrangements (24 s menu and run themes, 18 s shop/event themes) and added an in-game MUSIC & AUDIO CREDITS screen.
- All progress and saves remain local; the permanent signing key is unchanged.

## Deliverables

- `release/BachurRun-v1.0.1.apk` — signed release APK
- `release/BachurRun-v1.0.0.apk` — original signed release (still available)
- Complete Godot source project, original art/audio generators and generated assets
- `scripts/release.sh` — automatic version bump, build, sign, verify, tag and publish
- Permanent signing key stored outside the repository (see SIGNING_BACKUP.md)

## APK verification (v1.0.1)

| Check | Result |
| --- | --- |
| Package ID `com.fredsystems.bachurrun` | PASS |
| Version name `1.0.1` / version code `10001` | PASS |
| Certificate SHA-256 fingerprint `510D…023C` (unchanged from v1.0.0) | PASS |
| apksigner v2 and v3 scheme verification | PASS |
| ZIP integrity and 4-byte `.so` alignment | PASS |
| INTERNET, VIBRATE, REQUEST_INSTALL_PACKAGES permissions | PASS |
| Adaptive launcher icon resources and credits script present | PASS |
| SHA-256 of signed APK | `9c161f7a26bfd2c51b363ca92672a37b665b9bafa94459a88b93aa67181d71b1` |
| Size | 30,442,369 bytes |
| GitHub release asset digest | identical SHA-256 (verified via GitHub API) |

## Automated tests

`godot --headless --path . --script res://game/tests/test_core.gd` — 43/43 checks passed.

New checks include frequent vehicle spawning, ground coverage behind the camera, and APK
certificate/package parsing against the current release APK.

Scene smoke tests: splash, main menu, character select, shop, missions, achievements,
settings and runner all instantiate and run headless without script errors; the runner scene
was exercised for 500 frames. Build verification via `tools/verify_apk.py` reports
`all_passed: true`.

## In-app update path

v1.0.1 is a real newer release, so a v1.0.0 install will see it through Settings → Check for
Updates. The checker compares versions from `https://api.github.com/repos/Fred-Systems/BachurRun/releases/latest`,
shows notes and size, and verifies SHA-256 digest, file size, package ID, version name and
the baked signing-certificate fingerprint before opening Android's installer. The live GitHub
digest for `BachurRun-v1.0.1.apk` matches the locally signed APK. A physical tap-through of
the Android install confirmation remains outstanding because no device is available.

## Duoqin F21 Pro

Physical device testing was NOT possible: no device or adb connection was available. The
build targets compact portrait, GLES compatibility, 30 FPS low profile and large touch
targets; physical testing on the Duoqin F21 Pro remains outstanding.

## Limitations

- AAB is still not produced: Godot requires a Gradle build for AAB and its template/cache
  exceeded available disk space in this environment. The signed APK is complete.
- No Blender or AI image-generation tool was available; artwork is original Pillow-generated
  and 3D models are original low-poly meshes generated in GDScript.
- No third-party soundtrack was used: a CC BY source was license-verified but only offered
  MP3, which cannot be decoded with the available stdlib-only toolchain. The menu and game
  music are richer original synthesized compositions, credited in Settings.
