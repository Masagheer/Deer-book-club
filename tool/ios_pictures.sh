#!/bin/bash
# Opens the simulator build on an iPhone and an iPad and keeps a picture of
# each in shots/. Fails when the app can't stay open. Used by the iOS check on
# GitHub and on Codemagic, after `flutter build ios --simulator`.
set -euo pipefail
mkdir -p shots

open_on() { # name of the picture, start of the device's name
  local id
  id=$(xcrun simctl list devices available -j | python3 -c "
import json, sys
for runtime, devices in sorted(json.load(sys.stdin)['devices'].items(), reverse=True):
    for d in devices:
        if 'iOS' in runtime and d['name'].startswith(sys.argv[1]):
            print(d['udid']); sys.exit()
sys.exit('no such simulator')" "$2")
  xcrun simctl boot "$id"
  xcrun simctl bootstatus "$id" -b > /dev/null
  xcrun simctl install "$id" build/ios/iphonesimulator/Runner.app
  xcrun simctl launch "$id" com.deerbookclub.app
  sleep 40
  xcrun simctl io "$id" screenshot "shots/$1.png"
  # still running? terminate fails when the app has crashed
  xcrun simctl terminate "$id" com.deerbookclub.app
  xcrun simctl shutdown "$id"
}

open_on iphone 'iPhone 1'
open_on ipad 'iPad Pro 13'
