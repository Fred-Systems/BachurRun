# Build and test report — Bachur Run v1.0.3

Build date: 2026-12-04
Engine: Godot 4.7.2-stable (arm64 Linux), GL Compatibility renderer
Repository: https://github.com/Fred-Systems/BachurRun
Release: https://github.com/Fred-Systems/BachurRun/releases/tag/v1.0.3

## What changed in v1.0.3

- Ground flicker fixed: the road top surface was at y=0.15 while lane markings sat at y=0.02,
  causing depth fighting every time a tile recycled. The road top is now y=0 and all markings,
  curbs and props are placed above it.
- One life per run, like Subway Surfers: a crash ends the run. A shield still saves one hit;
  the new rare/expensive **Revive** item (750 coins, buyable in Shop → Power-Ups) automatically
  continues a run once and is consumed. HUD shows `REVIVE xN` when owned.
- Android physical Back is now explicitly handled and marked as consumed. Project setting
  `application/config/quit_on_go_back=false` also prevents the activity from exiting; Back
  pauses/resumes in-run, returns to menu from submenus, and returns to menu from Game Over.
- Splash redesigned as a viewport-anchored layout with `LOADING BACHUR RUN...`, clamped logo
  width and a proportional progress bar. Godot's boot-splash branding image was removed to
  avoid a wide cropped image before the game scene starts.
- Settings, Pause and Game Over overlays rebuilt as anchored full-rect scroll views, so no
  content is cut off on short screens.
- More modern scenery: original Hebrew signage sprites on street signs, Mitzvah Tanks and
  buses; neighborhood entry arches; a distant skyline layer; textured/bevelled meshes and
  softened shadows retained from v1.0.2.

## Deliverables

- Signed APKs for v1.0.0, v1.0.1, v1.0.2 and v1.0.3 in `release/`
- Full Godot source, original art/audio/texture/signage generators
- `scripts/release.sh` automatic release pipeline; same permanent signing key throughout

## APK verification (v1.0.3)

| Check | Result |
| --- | --- |
| Package ID `com.fredsystems.bachurrun` | PASS |
| Version `1.0.3` / code `10003` | PASS |
| Certificate SHA-256 `510D1D…CB99023C` (unchanged) | PASS |
| apksigner v2 + v3 | PASS |
| ZIP integrity and `.so` alignment | PASS |
| Permissions (INTERNET, VIBRATE, REQUEST_INSTALL_PACKAGES) | PASS |
| Signage textures and scenery code bundled | PASS |
| SHA-256 | `55408adfb6ba36e90a7b9f77198ab3f577b3d9c57184f9cd81caab3fe3a53878` |
| Size | 30,301,078 bytes |
| GitHub release asset digest | identical SHA-256 |

## Tests

- Core headless suite: **49/49 checks passed**.
- Gameplay integration: a hit with no item ends the run (state 3); a hit with a purchased
  Revive keeps the run going (state 1) and consumes the item.
- Update checker end-to-end (headless, simulated old client): detected v1.0.1 from live GitHub,
  downloaded, verified checksum/package/version/certificate and reached "UPDATE VERIFIED".
- All eight scene smoke tests pass; runner exercised for 300+ frames.
- `tools/verify_apk.py`: `all_passed: true`.

## Limitations

- Physical Duoqin F21 Pro testing remains outstanding (no device/adb available).
- AAB is still not produced: Godot requires a Gradle build and the template/cache exceeded
  available disk space.
- Art is original Pillow-generated and 3D is original procedural geometry; no Blender or AI
  model/image tool was available in this environment.
