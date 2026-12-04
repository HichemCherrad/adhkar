#!/bin/sh
# Builds Adhkar.ipa for a jailbroken iPhone. Needs macOS with Xcode 16 or newer.
set -e
cd "$(dirname "$0")"
rm -rf build Payload Adhkar.ipa
xcodebuild -project Adhkar.xcodeproj -target Adhkar -configuration Release -sdk iphoneos \
  SYMROOT="$PWD/build" CODE_SIGNING_ALLOWED=NO build
mkdir Payload
cp -R build/Release-iphoneos/Adhkar.app Payload/
codesign --force --sign - Payload/Adhkar.app   # ad-hoc signature
zip -qry Adhkar.ipa Payload
rm -rf Payload
echo "Done: $PWD/Adhkar.ipa"
