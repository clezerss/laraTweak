#!/bin/zsh
# build.sh - builds laraTweak (arm64e) for test devices; prints only errors and the result line
cd "$(dirname "$0")"
if [ -f tools/make_source.py ]; then
  python3 tools/make_source.py source --inline jinsb/default_source.json >/dev/null || exit 1
fi
# Для LiveContainer можно пробовать ARCHS=arm64, но движок/инжект оригинала рассчитан на arm64e.
ARCHS_LIST=${ARCHS_LIST:-arm64e}
xcodebuild -project jinsb.xcodeproj -scheme jinsb -configuration Debug -sdk iphoneos -derivedDataPath build \
  DEVELOPMENT_TEAM=${TEAM:-76QDYF5NP6} PRODUCT_BUNDLE_IDENTIFIER=${BID:-com.laratweak.app} ARCHS="$ARCHS_LIST" ONLY_ACTIVE_ARCH=NO \
  -allowProvisioningUpdates build 2>&1 | grep -E " error:|BUILD (SUCCEEDED|FAILED)"
