#!/usr/bin/env bash
# Kurar, açar, 25 saniye bekler: uygulama hâlâ açık olmalı ve çökmemeli.
set -euo pipefail
apk=$1 app=$2
adb install -r "$apk"
adb logcat -c
adb shell monkey -p "$app" -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 25
adb exec-out screencap -p > out/ekran.png
adb logcat -d > out/logcat.txt
adb shell pidof "$app" || { echo "uygulama kapandı"; grep -A20 "FATAL EXCEPTION" out/logcat.txt; exit 1; }
if grep -q "FATAL EXCEPTION" out/logcat.txt; then grep -A20 "FATAL EXCEPTION" out/logcat.txt; exit 1; fi
if grep -E "E/flutter|E flutter" out/logcat.txt; then echo "Flutter hatası var"; exit 1; fi
