import 'package:flutter/foundation.dart';

/// Where the app's ads come from. To switch on real ads, once the app is
/// public in a store and AdMob has approved it:
///
/// 1. Paste the two ad unit ids from AdMob below (they contain a "/").
/// 2. Paste the two app ids (they contain a "~") in
///    android/app/src/main/AndroidManifest.xml and ios/Runner/Info.plist.
/// 3. Set [kRealAds] to true.
///
/// Never tap your own real ads: Google can close the AdMob account for it.
/// That is why only the store build ever shows real ones.
const kRealAds = false;

const _realAndroid = '';
const _realIos = '';

// Google's public test ads. They always load and never earn money.
const _testAndroid = 'ca-app-pub-3940256099942544/1033173712';
const _testIos = 'ca-app-pub-3940256099942544/4411468910';

String get afterReadingAdId {
  final ios = defaultTargetPlatform == TargetPlatform.iOS;
  final real = ios ? _realIos : _realAndroid;
  if (kRealAds && kReleaseMode && real.isNotEmpty) return real;
  return ios ? _testIos : _testAndroid;
}
