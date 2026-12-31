import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_links/app_links.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/services/app_notifier.dart';
import 'package:deer_bookclub_app/screens/Auth/onboarding_page.dart';
import 'package:deer_bookclub_app/screens/Notificcations/notifications.dart';
import 'package:deer_bookclub_app/screens/homepage.dart';
import 'package:deer_bookclub_app/screens/account/other_account.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclub_details_page.dart';
import 'package:deer_bookclub_app/widgets/popups/bookclub_join_popup.dart';
import 'package:deer_bookclub_app/services/account_switcher.dart';
import 'package:deer_bookclub_app/services/app_theme.dart';
import 'package:deer_bookclub_app/services/app_usage.dart';
import 'package:deer_bookclub_app/widgets/theme/theme_snap.dart';
import 'package:deer_bookclub_app/services/goodreads/goodreads_import_announcer.dart';
import 'package:deer_bookclub_app/widgets/layout/screen_fit.dart';


// lets us open pages from outside a widget (when a notification is tapped)
final navigatorKey = GlobalKey<NavigatorState>();
final _appLinks = AppLinks();
StreamSubscription<Uri>? _linkSub;

Future<void> main() async {
  // enable immersive mode - app takes full screen so no android navbar etc.
  WidgetsFlutterBinding.ensureInitialized();
  AppUsage.instance.watchErrors();

  // connect to supabase database
  const supabaseUrl = 'https://jilzlknrrtipfxkxijqg.supabase.co';
  const supabaseKey = 'sb_publishable_XRAqMRYvKgltMmPy9qZHxA_UzpdWsz0';

  // light or dark and the app's colour, known before anything is drawn
  final theme = AppTheme.load();

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseKey,
  );

  // remembers signed-in accounts (must come after initialize)
  await AccountSwitcher.instance.init(url: supabaseUrl, anonKey: supabaseKey);
  await theme;
  unawaited(AppUsage.instance.start());

  // restart notifications whenever the account changes.
  // This also runs for a user who is already logged in when the app opens.
  String? notifierUserId;
  Supabase.instance.client.auth.onAuthStateChange.listen((data) {
    final userId = data.session?.user.id;
    if (userId == null) {
      AppNotifier.stop();
      DeepLinkService.homeReady = false; // logged out: links wait for the next login
    } else if (userId != notifierUserId) {
      AppNotifier.stop(); // drop the previous account's notifications
      AppNotifier.start();
    }
    notifierUserId = userId;
  });

  // Supabase.instance.client.auth.onAuthStateChange.listen((data) {
  //   if (data.session != null) {
  //     AppNotifier.start();
  //   } else {
  //     AppNotifier.stop();
  //     DeepLinkService.homeReady = false; // logged out: links wait for the next login
  //   }
  // });

  // // already logged in when the app opens
  // if (Supabase.instance.client.auth.currentUser != null) {
  //   AppNotifier.start();
  // }

  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
  );

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  // tells the user when a Goodreads import finishes in the background
  GoodreadsImportAnnouncer.instance.init(navigatorKey);

  // deeplinkservice
  DeepLinkService.init();

  // run app
  runApp(MyApp(
    signedIn: Supabase.instance.client.auth.currentSession != null,
  ));

  // phone notifications. This can wait for the user to answer the permission
  // question, so it must come after the first screen is up.
  unawaited(AppNotifier.init(
    onTap: () {
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => const NotificationPage()),
      );
    },
  ).catchError((Object e) => debugPrint('NOTIFICATIONS SETUP ERROR: $e')));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.signedIn = false});

  /// Someone is already logged in: open their home page, skip the intro.
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppTheme.mode, AppTheme.color]),
      builder: (context, _) => _app(AppTheme.mode.value),
    );
  }

  Widget _app(ThemeMode mode) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Deer Bookclub',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: mode,
      // every page changes in the same frame instead of fading
      themeAnimationStyle: AnimationStyle.noAnimation,
      // ScreenFit makes every page fit iPads and iPhones with a notch
      builder: (context, child) =>
          ThemeSnap(child: ScreenFit(child: child!)),
      home: signedIn ? const HomePage() : const OnBoardingPage(),
      debugShowCheckedModeBanner: false,
      // home: const MyHomePage(),
    );
  }
}

class DeepLinkService {
  static final AppLinks _appLinks = AppLinks();
  static StreamSubscription<Uri>? _subscription;

  static void init() {
    _appLinks.getInitialLink().then((u) { if (u != null) _handleUri(u); });
    _subscription = _appLinks.uriLinkStream.listen(
      _handleUri,
      onError: (error) => debugPrint('DEEP LINK ERROR: $error'),
    );
  }

  // static void init() {
  //   _subscription = _appLinks.uriLinkStream.listen(
  //     (uri) {
  //       _handleUri(uri);
  //     },
  //     onError: (error) {
  //       print('❌ Deep link error: $error');
  //     },
  //   );
  // }

  static String? _pendingBookclubId;
  static bool homeReady = false; // true once the user is past onboarding/login

  static void _handleUri(Uri uri) {
    print('🔗 DEEP LINK: $uri');

    String? kind;
    String? id;

    if (uri.scheme == 'deerbookclub') {
      kind = uri.host;
      id = uri.pathSegments.isEmpty ? null : uri.pathSegments.first;
    } else if (uri.host == 'deerbookclub.com' && uri.pathSegments.length >= 2) {
      kind = uri.pathSegments[0];
      id = uri.pathSegments[1];
    }
    if (kind == null || id == null) return;

    if (kind == 'user') {
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => OtherAccountDetailsPage(userId: id!)),
      );
    } else if (kind == 'bookclub') {
      _pendingBookclubId = id; // only remember it
      // already on the main page? open it now. Otherwise the main page will.
      if (homeReady && Supabase.instance.client.auth.currentUser != null) {
        final ctx = navigatorKey.currentContext;
        if (ctx != null) openPending(ctx);
      }
    }
  }

  /// Called by the main page, and by the handler above
  static void openPending(BuildContext context) {
    final id = _pendingBookclubId;
    if (id == null) return;
    if (Supabase.instance.client.auth.currentUser == null) return; // not logged in: keep it
    _pendingBookclubId = null;
    openBookclub(context, id); // the popup function
  }

  static void _openBookclub(String id) {
    final ctx = navigatorKey.currentContext;
    if (ctx != null) openBookclub(ctx, id);
  }

  /// Call after a successful login
  // static void openPending() {
  //   final id = _pendingBookclubId;
  //   if (id == null) return;
  //   _pendingBookclubId = null;
  //   _openBookclub(id);
  // }

  static void dispose() {
    _subscription?.cancel();
  }
}