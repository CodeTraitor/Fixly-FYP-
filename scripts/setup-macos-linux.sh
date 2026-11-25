#!/usr/bin/env bash
set -euo pipefail
flutter create --platforms=android --org com.fixly .
flutter pub get
flutter analyze
flutter test
printf '\nConnect an Android device and run: flutter run\n'
