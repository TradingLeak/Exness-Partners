#!/bin/bash
# Build ExnessPartners.ipa locally on a Mac with Xcode installed.
set -e

cd "$(dirname "$0")"

echo "==> Building (unsigned)..."
xcodebuild -project ExnessPartners.xcodeproj \
  -scheme ExnessPartners \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  build

echo "==> Packaging IPA..."
rm -rf Payload
mkdir -p Payload
cp -R build/Build/Products/Release-iphoneos/ExnessPartners.app Payload/
# Ad-hoc sign so sideload tools accept the IPA.
codesign --force --sign - --deep Payload/ExnessPartners.app || true
zip -r ExnessPartners.ipa Payload

echo "==> Done: $(pwd)/ExnessPartners.ipa"
