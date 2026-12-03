#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

NO_BUMP=0
NO_PUBLISH=0
FORCE=0
for arg in "$@"; do
	case "$arg" in
		--no-bump) NO_BUMP=1 ;;
		--no-publish) NO_PUBLISH=1 ;;
		--force) FORCE=1 ;;
		--help|-h)
			echo "Usage: ./scripts/release.sh [--no-bump] [--no-publish] [--force]"
			echo "  --no-bump     build the version already in version.json"
			echo "  --no-publish  build and verify locally without git tag / GitHub release"
			echo "  --force       local rebuild only (requires --no-publish)"
			exit 0
			;;
		*) echo "Unknown option: $arg" >&2; exit 2 ;;
	esac
done

die() { echo "ERROR: $*" >&2; exit 1; }

SECRETS="${BACHUR_RUN_SECRETS:-$HOME/.bachurrun/secure/keystore.env}"
[ -f "$SECRETS" ] || die "Signing secrets not found at $SECRETS"
set -a
# shellcheck disable=SC1090
source "$SECRETS"
set +a
: "${KEYSTORE_PATH:?KEYSTORE_PATH missing}"
: "${KEYSTORE_PASSWORD:?KEYSTORE_PASSWORD missing}"
: "${KEY_ALIAS:?KEY_ALIAS missing}"
: "${KEY_PASSWORD:?KEY_PASSWORD missing}"
[ -f "$KEYSTORE_PATH" ] || die "Keystore file missing: $KEYSTORE_PATH"

GODOT="${GODOT_BIN:-godot}"
command -v "$GODOT" >/dev/null 2>&1 || die "Godot not found; set GODOT_BIN=/path/to/godot"
ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
ANDROID_SDK_ROOT="$ANDROID_HOME"
export ANDROID_HOME ANDROID_SDK_ROOT
BT=""
for candidate in $(ls -d "$ANDROID_HOME"/build-tools/* 2>/dev/null | sort -V -r); do
	if [ -f "$candidate/lib/apksigner.jar" ]; then
		BT="$candidate"
		break
	fi
done
[ -n "$BT" ] || die "Android build-tools with apksigner not found under $ANDROID_HOME"

if [ "$NO_BUMP" -eq 0 ]; then
	python3 - <<'PY'
import json
import pathlib
import re

v = json.load(open("version.json"))
parts = v["version"].split(".")
parts[-1] = str(int(parts[-1]) + 1)
v["version"] = ".".join(parts)
v["version_code"] = int(v["version_code"]) + 1
with open("version.json", "w") as f:
    json.dump(v, f, indent=2)
    f.write("\n")
p = pathlib.Path("project.godot")
s = p.read_text()
s = re.sub(r'config/version="[^"]+"', 'config/version="%s"' % v["version"], s)
p.write_text(s)
print("Bumped to v%s (code %d)" % (v["version"], v["version_code"]))
PY
fi

VER="$(python3 -c 'import json;print(json.load(open("version.json"))["version"])')"
CODE="$(python3 -c 'import json;print(json.load(open("version.json"))["version_code"])')"
OUT="release/BachurRun-v${VER}.apk"
UNSIGNED="release/BachurRun-v${VER}-unsigned.apk"
if [ -f "$OUT" ]; then
	[ "$FORCE" -eq 1 ] && [ "$NO_PUBLISH" -eq 1 ] || die "$OUT already exists; never reuse a version"
fi

TMP_CERT="$(mktemp)"
trap 'rm -f "$TMP_CERT"' EXIT
keytool -exportcert -alias "$KEY_ALIAS" -keystore "$KEYSTORE_PATH" -storepass "$KEYSTORE_PASSWORD" -rfc -file "$TMP_CERT" >/dev/null 2>&1
FP="$(python3 - "$TMP_CERT" <<'PY'
import base64
import hashlib
import sys
lines = [l.strip() for l in open(sys.argv[1]) if "-----" not in l]
print(hashlib.sha256(base64.b64decode("".join(lines))).hexdigest().upper())
PY
)"
echo "Certificate SHA-256: $FP"

python3 - "$VER" "$CODE" <<'PY'
import pathlib
import sys
ver, code = sys.argv[1], sys.argv[2]
s = pathlib.Path("export_presets.cfg.template").read_text()
s = s.replace("__VERSION_NAME__", ver).replace("__VERSION_CODE__", code)
pathlib.Path("export_presets.cfg").write_text(s)
PY

echo "Exporting unsigned APK..."
"$GODOT" --headless --path . --export-release Android "$UNSIGNED" > /tmp/bachurrun-export.log 2>&1 || true
[ -f "$UNSIGNED" ] || die "Godot did not produce $UNSIGNED (see /tmp/bachurrun-export.log)"

echo "Signing with the permanent release key..."
rm -f "$OUT" "${OUT}.idsig"
java -jar "$BT/lib/apksigner.jar" sign \
	--ks "$KEYSTORE_PATH" --ks-key-alias "$KEY_ALIAS" \
	--ks-pass "pass:$KEYSTORE_PASSWORD" --key-pass "pass:$KEY_PASSWORD" \
	--v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true \
	--out "$OUT" "$UNSIGNED"

echo "Verifying APK..."
CERT_FINGERPRINT="$FP" VERSION_NAME="$VER" VERSION_CODE="$CODE" python3 tools/verify_apk.py "$OUT"
java -jar "$BT/lib/apksigner.jar" verify --verbose --print-certs "$OUT" | head -8

echo "Running core tests..."
"$GODOT" --headless --path . --script res://game/tests/test_core.gd | tail -3

if [ "$NO_PUBLISH" -eq 0 ]; then
	git add version.json project.godot
	if ! git diff --cached --quiet; then
		git commit -m "Release v${VER}"
	fi
	git tag -a "v${VER}" -m "Bachur Run v${VER}" 2>/dev/null || true
	git push origin HEAD --tags
	gh release create "v${VER}" "$OUT" "${OUT%.apk}-verification.json" \
		--title "Bachur Run v${VER}" \
		--notes "Bachur Run v${VER} (Android version code ${CODE}).

Signed with the permanent Bachur Run release key. SHA-256 certificate fingerprint: ${FP}

- Original offline Jewish endless runner for Android
- 14 playable characters, four neighborhoods, shop, missions, achievements and daily rewards
- Optional in-app update checker using GitHub Releases
- Optimized for compact portrait screens (low / medium / high graphics profiles)

Install the APK on Android 7.0+ and confirm the installation prompt. Progress stays local on the device." \
		--verify-tag
fi

echo "DONE: $OUT (v${VER}, code ${CODE})"
