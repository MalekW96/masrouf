#!/usr/bin/env bash
# Copies masrouf.html into the Android app, the iOS app and the web version (docs/),
# checks that every version number matches, and writes the in-app update feed docs/update.json.
set -euo pipefail
cd "$(dirname "$0")/.."

SRC=masrouf.html
V=$(sed -n 's/.*const APP_VERSION="\([0-9]*\.[0-9]*\.[0-9]*\.[0-9]*\)".*/\1/p' "$SRC" | head -1)
MIN_SHELL=$(sed -n 's/.*const MIN_SHELL="\([0-9.]*\)".*/\1/p' "$SRC" | head -1)
[ -n "$V" ] || { echo "APP_VERSION not found in $SRC (expected four parts, e.g. 1.0.0.0)"; exit 1; }

IFS=. read -r A B C D <<<"$V"
AV=$(sed -n 's/.*versionName = "\(.*\)".*/\1/p' android/app/build.gradle.kts)
IM=$(sed -n 's/.*MARKETING_VERSION: "\(.*\)".*/\1/p' ios/project.yml)
IB=$(sed -n 's/.*CURRENT_PROJECT_VERSION: "\(.*\)".*/\1/p' ios/project.yml)
DV=$(sed -n 's/.*"masroufVersion": "\(.*\)".*/\1/p' desktop/package.json)
DM=$(sed -n 's/^  "version": "\(.*\)".*/\1/p' desktop/package.json)

fail=0
[ "$AV" = "$V" ] || { echo "✗ Android versionName is $AV, expected $V"; fail=1; }
[ "$IM" = "$A.$B.$C" ] || { echo "✗ iOS MARKETING_VERSION is $IM, expected $A.$B.$C"; fail=1; }
[ "$IB" = "$D" ] || { echo "✗ iOS CURRENT_PROJECT_VERSION is $IB, expected $D"; fail=1; }
[ "$DV" = "$V" ] || { echo "✗ desktop/package.json masroufVersion is $DV, expected $V"; fail=1; }
[ "$DM" = "$A.$B.$C" ] || { echo "✗ desktop/package.json version is $DM, expected $A.$B.$C"; fail=1; }
grep -q "## $V" CHANGELOG.md || { echo "✗ CHANGELOG.md has no '## $V' entry"; fail=1; }
[ $fail = 0 ] || exit 1

for dir in android/app/src/main/assets/web ios/Masrouf/Web desktop/web; do
  mkdir -p "$dir"
  cp "$SRC" "$dir/index.html"
  printf '%s' "$V" > "$dir/version.txt"
done

mkdir -p docs
cp docs/icon-192.png docs/apple-touch-icon.png docs/manifest.webmanifest desktop/web/
cp "$SRC" docs/index.html          # the web version
cp "$SRC" docs/masrouf.html        # the file phones download for in-app updates

python3 - "$V" "$MIN_SHELL" <<'PY'
import hashlib, json, re, sys
v, min_shell = sys.argv[1], sys.argv[2] or "1.0.0.0"
html = open("masrouf.html", encoding="utf-8").read()
m = re.search(r'const RELEASE_NOTES=(\[.*?\]);', html, re.S)
notes = json.loads(m.group(1)) if m else []
sha = hashlib.sha256(open("masrouf.html", "rb").read()).hexdigest()
json.dump({"version": v, "minShell": min_shell, "file": "masrouf.html", "sha256": sha, "notes": notes},
          open("docs/update.json", "w"), indent=2)
print(f"✓ docs/update.json → v{v} (needs app shell ≥ {min_shell}), sha256 {sha[:12]}…")
PY
touch docs/.nojekyll
echo "✓ Synced v$V to Android, iOS and docs/"
