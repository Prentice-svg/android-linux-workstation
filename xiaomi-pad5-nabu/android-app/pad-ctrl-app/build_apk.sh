#!/usr/bin/env bash
set -euo pipefail

export PATH="/opt/homebrew/Cellar/openjdk@17/17.0.21.1/bin:$PATH"
export JAVA_HOME="/opt/homebrew/Cellar/openjdk@17/17.0.21.1/libexec/openjdk.jdk/Contents/Home"

DIR="$(cd "$(dirname "$0")" && pwd)"
SDK="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
BT="$SDK/build-tools/34.0.0"
PLATFORM="$SDK/platforms/android-34/android.jar"
BUILD="$DIR/build"

rm -rf "$BUILD"
mkdir -p "$BUILD/gen" "$BUILD/obj" "$BUILD/dex" "$BUILD/res"

"$BT/aapt2" compile --dir "$DIR/res" -o "$BUILD/res/resources.zip"
"$BT/aapt2" link \
  -I "$PLATFORM" \
  --manifest "$DIR/AndroidManifest.xml" \
  -o "$BUILD/unsigned.apk" \
  --java "$BUILD/gen" \
  "$BUILD/res/resources.zip"

javac --release 11 \
  -classpath "$PLATFORM" \
  -d "$BUILD/obj" \
  "$DIR/src/com/prentice/padctrl/MainActivity.java" \
  "$BUILD/gen/com/prentice/padctrl/R.java"

"$BT/d8" --min-api 29 --lib "$PLATFORM" --output "$BUILD/dex" $(find "$BUILD/obj" -name '*.class')

cp "$BUILD/unsigned.apk" "$BUILD/withdex.apk"
(cd "$BUILD/dex" && zip -q "$BUILD/withdex.apk" classes.dex)

"$BT/zipalign" -f 4 "$BUILD/withdex.apk" "$BUILD/aligned.apk"

KEYSTORE="$DIR/debug.keystore"
if [ ! -f "$KEYSTORE" ]; then
  keytool -genkeypair -v -keystore "$KEYSTORE" -storepass android -alias androiddebugkey \
    -keypass android -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=PadControl,O=Prentice,C=CN" >/dev/null 2>&1
fi

"$BT/apksigner" sign \
  --ks "$KEYSTORE" \
  --ks-pass pass:android \
  --key-pass pass:android \
  --out "$DIR/PadControl.apk" \
  "$BUILD/aligned.apk"

ls -lh "$DIR/PadControl.apk"
echo "APK_BUILD_SUCCESS"
