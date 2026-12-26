#!/usr/bin/env bash
# ينزّل الـtoolchain اللي بيبني الـAPK من غير Gradle: build-tools 34 + android.jar + JDK 17.
# الحجم ~٧٠٠ ميجا والوقت دقيقتين على أول مرة، وبعدها بيعدّي.
#
#   bash scripts/setup-android.sh
#
# المكان: $ANDROID_SDK_HOME، أو .android-sdk جوه الريبو لو مش متحدد.
set -euo pipefail

SDK="${ANDROID_SDK_HOME:-$PWD/.android-sdk}"
mkdir -p "$SDK" && cd "$SDK"

[ -x android-14/aapt2 ] || {
  curl -sSLO https://dl.google.com/android/repository/build-tools_r34-linux.zip
  unzip -q -o build-tools_r34-linux.zip
}
[ -f android-34/android.jar ] || {
  curl -sSLO https://dl.google.com/android/repository/platform-34-ext7_r03.zip
  unzip -q -o platform-34-ext7_r03.zip
}
ls -d jdk-17* >/dev/null 2>&1 || {
  curl -sSL -o jdk17.tar.gz "https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jdk/hotspot/normal/eclipse"
  tar xzf jdk17.tar.gz
}
rm -f build-tools_r34-linux.zip platform-34-ext7_r03.zip jdk17.tar.gz
echo "toolchain ready in $SDK"
