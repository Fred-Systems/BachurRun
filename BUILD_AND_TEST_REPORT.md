# Build and test report — Bachur Run v1.0.0

Build date: 2026-12-03
Engine: Godot 4.7.2-stable (official arm64 Linux build), GL Compatibility renderer
Toolchain: OpenJDK 21, Android SDK platforms 34–37, build-tools 34.0.0/35.0.0, apksigner, JKS keystore
Repository: https://github.com/Fred-Systems/BachurRun
Release: https://github.com/Fred-Systems/BachurRun/releases/tag/v1.0.0

## Deliverables

- `release/BachurRun-v1.0.0.apk` — signed release APK
- Complete Godot source project, original art/audio generators and generated assets
- Animated splash screen, original logo and launcher icon sizes 48–512
- `scripts/release.sh` — automatic version bump, build, sign, verify, tag and publish
- Permanent signing key stored outside the repository (see SIGNING_BACKUP.md)

## APK verification

| Check | Result |
| --- | --- |
| Package ID `com.fredsystems.bachurrun` | PASS |
| Version name `1.0.0` / version code `10000` | PASS |
| Certificate SHA-256 fingerprint | PASS |
| apksigner v2 and v3 scheme verification | PASS |
| ZIP integrity and 4-byte `.so` alignment | PASS |
| INTERNET, VIBRATE, REQUEST_INSTALL_PACKAGES permissions | PASS |
| Game data present in APK | PASS |
| SHA-256 of signed APK | `7fb914cb11e7c2ff12b4dc175aac18e6c9b46b2b0aa64d085c86578e01b867e7` |

Godot intentionally exports an unsigned APK (it reports a missing release keystore warning);
`scripts/release.sh` then signs that APK with the permanent key using apksigner and verifies
the result. No private key material is written into the repository or export preset.

## Automated tests

`godot --headless --path . --script res://game/tests/test_core.gd`

41/41 checks passed, covering:

- 14 unique characters, four neighborhoods, upgrades, missions and achievements
- Save/load round trip, coin spending, unlocks, daily reward, records and achievements
- Lane movement, jump physics, slide timing and landing
- Track recycling, pattern spawning, collectible/hazard events and bounded entity count
- Neighborhood switching, version comparison and all asset presence checks
- APK certificate parsing, package-ID parsing and certificate fingerprint matching (when the built APK is present)

Scene smoke tests: `splash`, `main_menu`, `character_select`, `shop`, `missions`,
`achievements`, `settings`, `runner` — all instantiate and run headless without script errors;
the runner scene was exercised for 500 frames.

Build verification: `tools/verify_apk.py` reports `all_passed: true`.

## Duoqin F21 Pro

Physical device testing was NOT possible: no device or `adb` connection was available in the
build environment. The game is configured for compact portrait screens (480x854 reference
viewport, large touch targets, 17–22 px labels), uses the GLES compatibility renderer, starts
in the 30 FPS low profile and avoids Vulkan-dependent features. Physical testing on the
Duoqin F21 Pro remains outstanding.

## Limitations

- AAB was attempted but not produced. Godot 4.7 requires a Gradle build for AAB; the Android
  build template plus Gradle cache exceeded the available disk space in this environment.
  The signed APK is complete and installable.
- AI image/model generation tools and Blender were unavailable. All artwork is original and
  procedurally generated with Pillow; all 3D models are original low-poly meshes generated in
  GDScript. Audio is original synthesized WAV music/SFX.
- The in-app update checker was verified for version comparison, APK parsing and certificate
  checks against the v1.0.0 APK. A live end-to-end download of a future release cannot be
  tested until a v1.0.1 release exists.
- Android install confirmation is intentionally left to the Android system; the app opens the
  installer and never attempts a silent install.
