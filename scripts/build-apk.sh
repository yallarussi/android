#!/usr/bin/env bash
# يبني APK من مجلد تطبيق ويوقّعه، من غير Gradle: aapt2 → javac → d8 → zipalign → apksigner.
#
#   bash scripts/build-apk.sh <appdir> <out.apk>
#
# المجلد لازم يكون فيه: AndroidManifest.xml · res/ · src/ (*.java) · assets/ (اختياري)
# التوقيع: KEYSTORE_FILE + KEYSTORE_PASS، أو محليًا .keys/vrovik.jks و .keys/pass.txt.
# مفيش مفتاح = السكربت بيقف. مفيش APK غير موقّع بيتطلع من هنا.
set -euo pipefail

APPDIR="${1:?usage: build-apk.sh <appdir> <out.apk>}"
OUT="${2:?usage: build-apk.sh <appdir> <out.apk>}"
SDK="${ANDROID_SDK_HOME:-$PWD/.android-sdk}"
BT="$SDK/android-14"
PLAT="$SDK/android-34/android.jar"
JDK="$(ls -d "$SDK"/jdk-17* 2>/dev/null | head -1 || true)"
KS="${KEYSTORE_FILE:-.keys/vrovik.jks}"
KP="${KEYSTORE_PASS:-$(cat .keys/pass.txt 2>/dev/null || true)}"
ALIAS="${KEYSTORE_ALIAS:-vrovik}"
MIN_SDK="${MIN_SDK:-23}"
TARGET_SDK="${TARGET_SDK:-34}"

[ -d "$APPDIR" ] || { echo "STOP: مفيش مجلد تطبيق في $APPDIR" >&2; exit 1; }
[ -x "$BT/aapt2" ] || { echo "STOP: الـtoolchain مش موجود — شغّل scripts/setup-android.sh الأول" >&2; exit 1; }
[ -n "$JDK" ] || { echo "STOP: مفيش JDK في $SDK — شغّل scripts/setup-android.sh" >&2; exit 1; }
[ -f "$KS" ] || { echo "STOP: مفيش مفتاح توقيع في $KS (حط KEYSTORE_FILE أو .keys/vrovik.jks)" >&2; exit 1; }
[ -n "$KP" ] || { echo "STOP: مفيش كلمة سر للمفتاح (حط KEYSTORE_PASS أو .keys/pass.txt)" >&2; exit 1; }

mkdir -p "$(dirname "$OUT")"
rm -rf "$APPDIR/build"; mkdir -p "$APPDIR/build/gen" "$APPDIR/build/classes" "$APPDIR/build/dex"

"$BT/aapt2" compile --dir "$APPDIR/res" -o "$APPDIR/build/res.zip"
"$BT/aapt2" link -o "$APPDIR/build/base.apk" -I "$PLAT" \
  --manifest "$APPDIR/AndroidManifest.xml" -A "$APPDIR/assets" \
  --java "$APPDIR/build/gen" -R "$APPDIR/build/res.zip" \
  --auto-add-overlay --min-sdk-version "$MIN_SDK" --target-sdk-version "$TARGET_SDK"

find "$APPDIR/src" "$APPDIR/build/gen" -name '*.java' > "$APPDIR/build/srcs.txt"
"$JDK/bin/javac" -source 8 -target 8 -nowarn -bootclasspath "$PLAT" -classpath "$PLAT" \
  -d "$APPDIR/build/classes" @"$APPDIR/build/srcs.txt"
"$BT/d8" --lib "$PLAT" --min-api "$MIN_SDK" --output "$APPDIR/build/dex" \
  $(find "$APPDIR/build/classes" -name '*.class')
( cd "$APPDIR/build/dex" && zip -q -X ../base.apk classes.dex )

"$BT/zipalign" -f -p 4 "$APPDIR/build/base.apk" "$APPDIR/build/aligned.apk"
"$BT/apksigner" sign --ks "$KS" --ks-pass "pass:$KP" --key-pass "pass:$KP" \
  --ks-key-alias "$ALIAS" --v1-signing-enabled true --v2-signing-enabled true \
  --out "$OUT" "$APPDIR/build/aligned.apk"

"$BT/apksigner" verify --print-certs "$OUT" | head -6
"$BT/aapt2" dump badging "$OUT" | head -6
ls -la "$OUT"
