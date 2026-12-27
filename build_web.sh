#!/usr/bin/env bash
set -e
echo "Building AI Chat & Character Studio for Web..."
flutter build web --release
echo "Web build complete! Output is located in build/web/"
echo "To serve locally, you can run: python3 -m http.server --directory build/web 8000"
