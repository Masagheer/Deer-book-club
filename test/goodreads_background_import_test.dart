import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:deer_bookclub_app/screens/Onboarding/goodreads/goodreads_file_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/goodreads/goodreads_finding_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/goodreads/goodreads_flow.dart';
import 'package:deer_bookclub_app/screens/Onboarding/goodreads/goodreads_intro_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/goodreads/goodreads_profile_page.dart';
import 'package:deer_bookclub_app/screens/Onboarding/goodreads/goodreads_shelf_page.dart';
import 'package:deer_bookclub_app/services/goodreads/goodreads_import_announcer.dart';
import 'package:deer_bookclub_app/services/goodreads/goodreads_import_controller.dart';
import 'package:deer_bookclub_app/widgets/goodreads/gr_widgets.dart';
import 'package:deer_bookclub_app/widgets/transitions/slide_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

String _b64(Object o) =>
    base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');

String _session(String id) {
  final exp =
      DateTime.now().add(const Duration(hours: 1)).millisecondsSinceEpoch ~/
          1000;
  return jsonEncode({
    'access_token':
        '${_b64({'alg': 'HS256', 'typ': 'JWT'})}.${_b64({'sub': id, 'exp': exp})}.${_b64('sig')}',
    'refresh_token': 'refresh-$id',
    'token_type': 'bearer',
    'expires_in': 3600,
    'expires_at': exp,
    'user': {
      'id': id,
      'aud': 'authenticated',
      'email': '$id@example.com',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'created_at': '2026-01-01T00:00:00Z',
    },
  });
}

const _csv = 'Book Id,Title,Author,ISBN,ISBN13,My Rating,Number of Pages,'
    'Date Read,Date Added,Exclusive Shelf,Read Count\n'
    '1,Emma,Jane Austen,,9780141439587,5,474,2024/01/02,2023/01/01,read,1\n'
    '2,Dracula,Bram Stoker,,9780141439846,4,488,2024/02/02,2023/01/01,read,1\n';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final import = GoodreadsImportController.instance;
  late Directory dir;
  late File csv;
  late Completer<void> covers; // cover lookups wait for this
  var library = <Map<String, dynamic>>[]; // what is already in user_books
  late GlobalKey<NavigatorState> navigator;

  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('goodreads_test');
    csv = await File('${dir.path}/library.csv').writeAsString(_csv);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.app_links/messages'),
        (_) async => null);
    messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (_) async => dir.path);
    // no font downloads: keep them waiting, the text uses the test font
    GoogleFonts.config.httpClient =
        MockClient((_) => Completer<http.Response>().future);
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'http://localhost',
      publishableKey: 'key',
      httpClient: MockClient((request) async => http.Response(
          jsonEncode(library), 200,
          request: request, headers: {'content-type': 'application/json'})),
      authOptions: const FlutterAuthClientOptions(
          detectSessionInUri: false, autoRefreshToken: false),
    );
  });

  tearDownAll(() => dir.delete(recursive: true));

  Future<void> signIn(WidgetTester tester, String id) => tester.runAsync(
      () => Supabase.instance.client.auth.recoverSession(_session(id)));

  Future<void> settle(WidgetTester tester) async {
    // not pumpAndSettle: the finding page animates forever
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Long enough for the popup, which waits a moment before it opens.
  Future<void> settlePopup(WidgetTester tester) async {
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await settle(tester);
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 700)));
    await settle(tester);
  }

  /// The app with one page, an announcer and nobody's import.
  Future<void> openApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    library = [];
    covers = Completer<void>();
    navigator = GlobalKey<NavigatorState>();
    await signIn(tester, 'alice');
    unawaited(import.reset());
    await settle(tester);
    GoodreadsImportAnnouncer.instance.init(navigator);
    await tester.pumpWidget(MaterialApp(
        navigatorKey: navigator, home: const Scaffold(body: Text('start'))));
  }

  /// Chooses the CSV and starts the import, up to waiting for covers.
  Future<void> startImport(WidgetTester tester) async {
    await tester.runAsync(() async {
      await import.selectFile(csv.path, 'library.csv', csv.lengthSync());
      http.runWithClient(
        () => unawaited(import.start()),
        () => MockClient((_) async {
          await covers.future;
          return http.Response('', 404);
        }),
      );
      while (import.phase != ImportPhase.matching) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
  }

  Future<void> onboardingFindingPage(WidgetTester tester) async {
    await openApp(tester);
    await startImport(tester);
    navigator.currentState!.push(SlideRoute(
        page: const GoodreadsIntroPage(), name: kGoodreadsIntroRoute));
    navigator.currentState!.push(SlideRoute(page: const GoodreadsFilePage()));
    navigator.currentState!
        .push(SlideRoute(page: const GoodreadsFindingPage()));
    await settle(tester);
  }

  testWidgets('finishing in the background opens the next step, then a popup',
      (tester) async {
    await onboardingFindingPage(tester);
    await tester.tap(find.text('Finish in background'));
    await settle(tester);

    expect(find.byType(GoodreadsProfilePage), findsOneWidget);
    expect(find.byType(GoodreadsFindingPage), findsNothing);
    expect(import.isRunning, isTrue);
    expect(find.text('We got your books!'), findsNothing);

    covers.complete();
    await settlePopup(tester);
    expect(find.text('We got your books!'), findsOneWidget);

    await tester.tap(find.text('Review your books'));
    await settle(tester);
    expect(find.byType(GoodreadsShelfPage), findsOneWidget);

    // leaving the review returns to the step the user was on
    await tester.tap(find.text('Review later'));
    await settle(tester);
    expect(find.byType(GoodreadsShelfPage), findsNothing);
    expect(find.byType(GoodreadsProfilePage), findsOneWidget);
    expect(find.text('We got your books!'), findsNothing);
  });

  testWidgets('the popup survives the page under it being replaced',
      (tester) async {
    await onboardingFindingPage(tester);
    await tester.tap(find.text('Finish in background'));
    covers.complete();
    await settlePopup(tester);
    expect(find.text('We got your books!'), findsOneWidget);

    unawaited(navigator.currentState!.pushAndRemoveUntil(
        MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('welcome'))),
        (_) => false));
    await settlePopup(tester);
    expect(find.text('welcome'), findsOneWidget);
    expect(find.text('We got your books!'), findsOneWidget);

    await tester.tap(find.text('Maybe later'));
    await settle(tester);
    expect(find.text('We got your books!'), findsNothing);
    expect(import.hasResumable, isTrue); // still there to review later
  });

  testWidgets('waiting on the page shows the result there, once',
      (tester) async {
    await onboardingFindingPage(tester);
    covers.complete();
    await settlePopup(tester);
    expect(find.text('Import successful'), findsOneWidget);
    expect(find.text('We got your books!'), findsNothing);
  });

  testWidgets('going back keeps importing and can show the progress again',
      (tester) async {
    await onboardingFindingPage(tester);
    navigator.currentState!.pop();
    await settle(tester);
    expect(import.inBackground, isTrue);

    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.byType(GoodreadsFindingPage), findsOneWidget);
    expect(import.isRunning, isTrue);
    expect(import.inBackground, isFalse);
  });

  testWidgets('another account never sees the popup, its owner does',
      (tester) async {
    await onboardingFindingPage(tester);
    await tester.tap(find.text('Finish in background'));
    await settle(tester);

    await signIn(tester, 'bob');
    covers.complete();
    await settlePopup(tester);
    expect(import.phase, ImportPhase.ready);
    expect(find.text('We got your books!'), findsNothing);

    // Bob's home page takes over the import, Alice's draft stays on the phone
    unawaited(GoodreadsImportAnnouncer.instance.homeOpened());
    await settlePopup(tester);
    expect(import.books, isEmpty);
    expect(find.text('We got your books!'), findsNothing);

    await signIn(tester, 'alice');
    unawaited(GoodreadsImportAnnouncer.instance.homeOpened());
    await settlePopup(tester);
    expect(import.books, hasLength(2));
    expect(find.text('We got your books!'), findsOneWidget);
    await tester.tap(find.text('Maybe later'));
    await settle(tester);
  });

  testWidgets('says so when every book is already in the library',
      (tester) async {
    await openApp(tester);
    library = [
      {'source': 'goodreads', 'source_book_id': '1', 'title': '', 'author': ''},
      {'source': 'goodreads', 'source_book_id': '2', 'title': '', 'author': ''},
    ];
    await startImport(tester);
    import.moveToBackground();
    covers.complete();
    await settlePopup(tester);
    expect(find.text('You\'re all caught up'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await settle(tester);
  });

  testWidgets('from account settings it returns to where it was opened',
      (tester) async {
    await openApp(tester);
    openGoodreadsImport(tester.element(find.text('start')));
    await settle(tester);
    expect(find.text('Skip'), findsNothing);
    expect(find.text('Skip for now'), findsNothing);

    await startImport(tester);
    navigator.currentState!
        .push(SlideRoute(page: const GoodreadsFilePage(onboarding: false)));
    await settle(tester);
    await tester.tap(find.text('Continue'));
    await settle(tester);
    await tester.tap(find.text('Finish in background'));
    await settle(tester);
    expect(find.text('start'), findsOneWidget);
    expect(find.byType(GoodreadsIntroPage), findsNothing);
    expect(find.byType(GoodreadsProfilePage), findsNothing);

    covers.complete();
    await settlePopup(tester);
    expect(find.text('We got your books!'), findsOneWidget);
    await tester.tap(find.text('Maybe later'));
    await settle(tester);
  });
}
