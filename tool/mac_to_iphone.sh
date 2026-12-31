#!/bin/bash
# Puts the app on your own iPhone from a Mac, with a free Apple account.
# Run it again whenever the app stops opening (after 7 days) or to update it:
#
#   bash -c "$(curl -fsSL https://raw.githubusercontent.com/Masagheer/Deer-book-club/main/tool/mac_to_iphone.sh)"
#
# It never asks for your Apple account: you sign in to that in Xcode only.
set -euo pipefail

repo=https://github.com/Masagheer/Deer-book-club.git
flutter_version=3.50.4 # the same as in codemagic.yaml
folder="$HOME/deer-iphone"
flutter="$folder/flutter"
app="$folder/app"
project=ios/Runner.xcodeproj/project.pbxproj

say() { printf '\n\033[1m%s\033[0m\n' "$*"; }
stop() { printf '\n\033[1;31mSTOPPED: %s\033[0m\n' "$*"; exit 1; }

[ "$(uname -s)" = Darwin ] || stop "This only works on a Mac."
[ -d /Applications/Xcode.app ] || stop "Install Xcode from the App Store first, then run this again."
free=$(df -g "$HOME" | awk 'NR==2 {print $4}')
[ "$free" -ge 15 ] || stop "Only $free GB is free on this Mac. At least 15 GB is needed."

say "1 of 5: Xcode"
if [ "$(xcode-select -p 2>/dev/null)" != /Applications/Xcode.app/Contents/Developer ]; then
  echo "Type the password of this Mac and press Return. You won't see it while you type."
  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
fi
xcodebuild -version 2>/dev/null || stop "Open Xcode once, press Agree and wait until it finishes, then run this again."
xcodebuild -checkFirstLaunchStatus || stop "Open Xcode once and wait until it finishes installing, then run this again."
xcrun --sdk iphoneos --show-sdk-version >/dev/null 2>&1 || stop "Open Xcode > Settings > Components, press Get next to iOS, then run this again."

say "2 of 5: Helper tools"
brew=/opt/homebrew/bin/brew
[ "$(uname -m)" = arm64 ] || brew=/usr/local/bin/brew
if [ ! -x "$brew" ]; then
  echo "This installs Homebrew (brew.sh). Type the Mac's password if it asks, and press Return to continue."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
eval "$("$brew" shellenv)"
command -v pod >/dev/null || brew install cocoapods

say "3 of 5: Flutter, which builds the app"
mkdir -p "$folder"
if [ "$(git -C "$flutter" describe --tags 2>/dev/null || true)" != "$flutter_version" ]; then
  rm -rf "$flutter"
  git clone --quiet --depth 1 -b "$flutter_version" https://github.com/flutter/flutter.git "$flutter"
fi
export PATH="$flutter/bin:$PATH"

say "4 of 5: The newest version of the app"
team=
if [ -d "$app/.git" ]; then
  cd "$app"
  # Xcode saved who signs the app in this file. Keep that, renew the rest.
  team=$(sed -n 's/.*DEVELOPMENT_TEAM = "\{0,1\}\([A-Z0-9]\{10\}\)"\{0,1\};.*/\1/p' "$project" | head -1)
  git checkout --quiet -- .
  git pull --quiet --ff-only
else
  git clone --quiet --depth 1 "$repo" "$app"
  cd "$app"
fi
flutter pub get
tool/ios_free_account.sh
if [ -z "$team" ]; then
  open -a Xcode ios/Runner.xcworkspace
  say "Xcode is opening. Do these there:"
  echo "  1. Menu Xcode > Settings > Accounts: add your Apple account."
  echo "  2. Click the blue Runner at the top left, then Runner under TARGETS."
  echo "  3. Open Signing & Capabilities and choose your name (Personal Team) next to Team."
  echo "  4. Connect the iPhone, unlock it and tap Trust. Turn on Settings > Privacy & Security > Developer Mode."
  echo "  5. Close Xcode, then run the same command again."
  exit 0
fi
TEAM="$team" perl -pi -e \
  's/^(\s*)(PRODUCT_BUNDLE_IDENTIFIER = com\.deerbookclub\.trial;)/$1DEVELOPMENT_TEAM = $ENV{TEAM};\n$1$2/' "$project"

say "5 of 5: Your iPhone"
phone=$(flutter devices --machine --device-timeout 20 2>/dev/null | /usr/bin/python3 -c '
import json, sys
text = sys.stdin.read()
found = json.loads(text[text.index("["):])
print(next((d["id"] for d in found
            if d.get("targetPlatform") == "ios" and not d.get("emulator")), ""))')
[ -n "$phone" ] || stop "No iPhone found. Connect it with the cable, unlock it, tap Trust, turn on Developer Mode, then run this again."
echo "Keep the iPhone connected and unlocked. The first time takes several minutes."
echo "If the Mac asks for a password for \"codesign\", type the Mac's password and press Always Allow."
echo "When you see a list of keys such as \"q Quit\", the app is on the iPhone: press q."
# "run" and not "build": only then Apple's site gets to know this iPhone.
if flutter run --release -d "$phone"; then
  say "Done. Look for Deer Bookclub on your iPhone."
else
  say "Look at your iPhone. If Deer Bookclub is there, it only needs your trust:"
  echo "  Settings > General > VPN & Device Management, tap your account, then Trust."
  echo "  If it isn't there, send Claude a photo of the red text above."
fi
