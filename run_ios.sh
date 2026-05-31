#!/bin/sh
cd "$(dirname "$0")/source/src" || exit 1
flutter pub get
flutter run "$@"
