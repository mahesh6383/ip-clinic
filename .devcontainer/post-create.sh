#!/usr/bin/env bash
set -eu

export ANDROID_HOME="${ANDROID_HOME:-/usr/local/lib/android}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"

flutter config --no-analytics
yes | sdkmanager --licenses >/dev/null
flutter doctor -v
