import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_links/app_links.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:deer_bookclub_app/services/app_notifier.dart';
import 'package:deer_bookclub_app/screens/Auth/onboarding_page.dart';
import 'package:deer_bookclub_app/screens/Notificcations/notifications.dart';
import 'package:deer_bookclub_app/screens/account/other_account.dart';

// lets us open pages from outside a widget (when a notification is tapped)
final navigatorKey = GlobalKey<NavigatorState>();
final _appLinks = AppLinks();
StreamSubscription<Uri>? _linkSub;

Future<void> main() async {
  // enable immersive mode - app takes full screen so no android navbar etc.
  WidgetsFlutterBinding.ensureInitialized();

  // connect to supabase database
  await Supabase.initialize(
    url: 'https://jilzlknrrtipfxkxijqg.supabase.co',
    publishableKey: 'sb_publishable_XRAqMRYvKgltMmPy9qZHxA_UzpdWsz0',
  );

  // phone notifications
  await AppNotifier.init(
    onTap: () {
      navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (_) => const NotificationPage()),
      );
    },
  );

  // start listening when logged in, stop when logged out
  Supabase.instance.client.auth.onAuthStateChange.listen((data) {
    if (data.session != null) {
      AppNotifier.start();
    } else {
      AppNotifier.stop();
    }
  });

  // already logged in when the app opens
  if (Supabase.instance.client.auth.currentUser != null) {
    AppNotifier.start();
  }

  SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.immersiveSticky,
  );

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );

  // deeplinkservice
  DeepLinkService.init();

  // run app
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE74265),
        ),
      ),
      home: OnBoardingPage(),
      debugShowCheckedModeBanner: false,
      // home: const MyHomePage(),
    );
  }
}

class DeepLinkService {
  static final AppLinks _appLinks = AppLinks();
  static StreamSubscription<Uri>? _subscription;

  static void init() {
    _subscription = _appLinks.uriLinkStream.listen(
      (uri) {
        _handleUri(uri);
      },
      onError: (error) {
        print('❌ Deep link error: $error');
      },
    );
  }

  static void _handleUri(Uri uri) {
    print('🔗 DEEP LINK: $uri');

    if (uri.scheme != 'deerbookclub') {
      return;
    }

    if (uri.host != 'user') {
      return;
    }

    if (uri.pathSegments.isEmpty) {
      return;
    }

    final userId = uri.pathSegments.first;

    print('👤 PROFILE USER ID: $userId');

    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (context) => OtherAccountDetailsPage(
          userId: userId,
        ),
      ),
    );
  }

  static void dispose() {
    _subscription?.cancel();
  }
}