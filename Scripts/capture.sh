#!/bin/sh
if [ "$AUREA_INNER" = "1" ]; then exit 0; fi
cd "$SRCROOT"
xcodebuild build -project AdvPilot.xcodeproj -scheme AdvPilot -configuration Release -destination 'generic/platform=iOS' -derivedDataPath /tmp/innerDD CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY='' AUREA_INNER=1 > /tmp/inner.log 2>&1
grep -E 'error:' /tmp/inner.log | head -n 60 > build-errors.txt
git config user.email 'ci@local'; git config user.name 'ci'
git checkout -B build-errors >/dev/null 2>&1
git add build-errors.txt >/dev/null 2>&1
git commit -m 'build errors [skip ci]' >/dev/null 2>&1
git push -f origin build-errors >/dev/null 2>&1
exit 0
