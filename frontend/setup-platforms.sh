#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# Generate native platform scaffolding without replacing the authored frontend.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
flutter create --project-name infernos_mvp --org com.infernos --platforms=android,ios "$tmp/infernos_mvp"
for platform in android ios; do
  if [ ! -d "$platform" ]; then cp -R "$tmp/infernos_mvp/$platform" .; fi
done
# Android release builds must declare network access.
python3 - <<'PY'
from pathlib import Path
p=Path('android/app/src/main/AndroidManifest.xml')
s=p.read_text()
if 'android.permission.INTERNET' not in s:
    s=s.replace('<application', '<uses-permission android:name="android.permission.INTERNET" />\n    <application',1)
s=s.replace('android:label="infernos_mvp"','android:label="Infernos MVP Arena"')
p.write_text(s)
PY
flutter pub get
