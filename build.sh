#!/usr/bin/env bash
set -e

echo "=== Building Local Llama Chat Flutter App ==="

echo "1. Getting Flutter dependencies..."
flutter pub get

echo "2. Cleaning previous builds..."
flutter clean
flutter pub get

echo "3. Building Android Release APK..."
flutter build apk --release

echo "=== Build Complete Successfully! ==="
echo "APK location: build/app/outputs/flutter-apk/app-release.apk"
