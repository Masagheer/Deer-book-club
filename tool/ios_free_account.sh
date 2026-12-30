#!/bin/bash
# Changes the iPhone project so that a free Apple account can sign it. For
# trying the app on your own iPhone only: never commit what this changes.
#  - its own app id, so the real one (com.deerbookclub.app) stays free
#  - no "Sign in with Apple", which needs the paid membership
set -euo pipefail
cd "$(dirname "$0")/.."
project=ios/Runner.xcodeproj/project.pbxproj
perl -pi -e 's/com\.deerbookclub\.app\b/com.deerbookclub.trial/g; $_ = "" if /CODE_SIGN_ENTITLEMENTS/' "$project"
if grep -q 'com.deerbookclub.app\|CODE_SIGN_ENTITLEMENTS' "$project"; then
  echo "The project was not changed as expected" >&2
  exit 1
fi
echo "Ready for a free Apple account"
