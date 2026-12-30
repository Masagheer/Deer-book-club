import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_ids.dart';

/// One loaded ad, ready to be shown once.
abstract class ReadyAd {
  /// Completes when the reader closed the ad, or when it couldn't be shown.
  Future<void> show();
  void dispose();
}

/// Where ads come from. Tests put their own here.
abstract class AdSource {
  /// Asks the privacy question where the law wants one. True: ads may load.
  Future<bool> askConsent();

  /// Null when there is no ad to show.
  Future<ReadyAd?> load();

  /// Whether this person must be able to change their answer later.
  Future<bool> canChangeConsent();
  Future<void> changeConsent();
}

/// The full-screen ad between closing a book and the streak page.
///
/// An ad is only ever a bonus: without internet, consent or an ad to show,
/// everything here returns quietly and the reader goes on.
class AdGate {
  AdGate._();

  /// Opening a book by accident and going straight back shows no ad. AdMob
  /// doesn't allow ads that follow every tap.
  static const shortVisit = Duration(seconds: 30);

  // Google drops an ad one hour after it was loaded.
  static const _freshFor = Duration(minutes: 50);
  static const _retryAfter = Duration(minutes: 2);

  @visibleForTesting
  static AdSource source = _GoogleAds();

  static ReadyAd? _ad;
  static Timer? _refresh;
  static DateTime? _openedAt;
  static Future<bool>? _consent;
  static final _no = Future.value(false);
  static int _visit = 0; // an ad that arrives after its book closed is dropped

  /// Call on the home page. Google wants this asked again on every start of
  /// the app, and shows a question only when there is one to answer.
  static Future<bool> askConsent() => _consent ??= _askConsent();

  static Future<bool> _askConsent() async {
    try {
      if (await source.askConsent()) return true;
    } catch (e) {
      debugPrint('AD CONSENT ERROR: $e');
    }
    _consent = null; // offline or no answer: asked again next time
    return false;
  }

  /// Call when a book opens, so the ad is ready when it closes.
  static void bookOpened() {
    _clear();
    _openedAt = clock();
    unawaited(_load(_visit, first: true));
  }

  /// Only the [first] try may ask the privacy question: a later one would put
  /// it on top of the page someone is reading.
  static Future<void> _load(int visit, {bool first = false}) async {
    ReadyAd? ad;
    try {
      if (first ? await askConsent() : await (_consent ?? _no)) {
        ad = await source.load();
      }
    } catch (e) {
      debugPrint('AD LOAD ERROR: $e');
    }
    if (visit != _visit) {
      ad?.dispose();
      return;
    }
    _ad?.dispose();
    _ad = ad;
    _refresh = Timer(
        ad == null ? _retryAfter : _freshFor, () => unawaited(_load(visit)));
  }

  /// Call when a book closes. Returns when the reader can go on.
  static Future<void> show() async {
    final opened = _openedAt;
    final ad = _ad;
    if (ad == null ||
        opened == null ||
        clock().difference(opened) < shortVisit) {
      bookClosed();
      return;
    }
    _ad = null; // shown once, and not thrown away while it is on screen
    bookClosed();
    try {
      await ad.show();
    } catch (e) {
      debugPrint('AD SHOW ERROR: $e');
    } finally {
      ad.dispose();
    }
  }

  /// Drops the ad that was waiting for this book.
  static void bookClosed() => _clear();

  static void _clear() {
    _visit++;
    _refresh?.cancel();
    _refresh = null;
    _openedAt = null;
    _ad?.dispose();
    _ad = null;
  }

  static Future<bool> canChangeConsent() async {
    try {
      return await source.canChangeConsent();
    } catch (_) {
      return false;
    }
  }

  static Future<void> changeConsent() async {
    await source.changeConsent();
    _consent = null; // the new answer counts from the next ad
  }

  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  @visibleForTesting
  static void reset(AdSource s) {
    _clear();
    _consent = null;
    source = s;
  }
}

class _GoogleAds implements AdSource {
  Future<void>? _started;

  @override
  Future<bool> askConsent() async {
    final info = ConsentInformation.instance;
    // The plugin's own callbacks lose some errors, so ask this first: it
    // throws here when the plugin is missing (tests, computers).
    await info.canRequestAds();

    final done = Completer<void>();
    info.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((error) {
        if (error != null) debugPrint('AD CONSENT: ${error.message}');
        done.complete();
      }),
      (error) {
        debugPrint('AD CONSENT: ${error.message}');
        done.complete();
      },
    );
    await done.future;
    return info.canRequestAds(); // also true with an answer from last time
  }

  Future<void> _start() async {
    // Members can be 16, so no ads made for adults.
    await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(maxAdContentRating: MaxAdContentRating.t));
    await MobileAds.instance.initialize();
  }

  @override
  Future<ReadyAd?> load() async {
    await (_started ??= _start());
    final loaded = Completer<ReadyAd?>();
    await InterstitialAd.load(
      adUnitId: afterReadingAdId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => loaded.complete(_GoogleAd(ad)),
        onAdFailedToLoad: (error) {
          debugPrint('AD LOAD: ${error.message}');
          loaded.complete(null);
        },
      ),
    );
    return loaded.future;
  }

  @override
  Future<bool> canChangeConsent() async =>
      await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
      PrivacyOptionsRequirementStatus.required;

  @override
  Future<void> changeConsent() =>
      ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('AD CONSENT: ${error.message}');
      });
}

class _GoogleAd implements ReadyAd {
  _GoogleAd(this._ad);
  final InterstitialAd _ad;

  @override
  Future<void> show() async {
    final closed = Completer<void>();
    void done() {
      if (!closed.isCompleted) closed.complete();
    }

    _ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => done(),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('AD SHOW: ${error.message}');
        done();
      },
    );
    await _ad.show();
    await closed.future;
    // the ad brings the phone's own bars back; hide them again like main.dart
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() => unawaited(_ad.dispose());
}
