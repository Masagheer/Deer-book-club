import 'dart:convert';
import 'dart:io';

import 'package:deer_bookclub_app/screens/epub/reader/comments/comment_sheet.dart';
import 'package:deer_bookclub_app/screens/epub/reader/models/reader_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'support/fake_backend.dart';

const _channel = MethodChannel('plugins.flutter.io/image_picker');
const _dot =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

void main() {
  late Directory temp;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.breeSerif();
    GoogleFonts.figtree();
    await GoogleFonts.pendingFonts();
    temp = Directory.systemTemp.createTempSync('camera');
  });
  tearDownAll(() => temp.deleteSync(recursive: true));

  /// Opens the comments and their add-image menu, with [camera] as the phone.
  Future<void> openMenu(
    WidgetTester t,
    Future<Object?> Function(MethodCall) camera, {
    Size size = const Size(390, 844),
  }) async {
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, camera);
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
    await t.runAsync(FakeBackend.start);

    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showCommentSheet(
              context: context,
              palette: const ReaderSettings(theme: ReaderTheme.dark).palette,
              bookId: 'b',
              bookclubId: 'c',
              draft: (start: 0, end: 4, quote: 'deer'),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.add_photo_alternate_outlined));
    await t.pumpAndSettle();
  }

  testWidgets('a photo from the camera waits in the comment box', (t) async {
    final photo = File('${temp.path}/photo.jpg')
      ..writeAsBytesSync(base64Decode(_dot));
    final asked = <MethodCall>[];
    await openMenu(t, (call) async {
      asked.add(call);
      return photo.path;
    });

    // first in the menu, above the gallery
    expect(
      t.getTopLeft(find.text('Take a photo')).dy,
      lessThan(t.getTopLeft(find.text('Photo or GIF from gallery')).dy),
    );
    await t.tap(find.text('Take a photo'));
    await t.pumpAndSettle();

    expect(asked.single.method, 'pickImage');
    expect(asked.single.arguments['source'], 0); // 0 camera, 1 gallery
    expect(asked.single.arguments['maxWidth'], 1600);
    expect(
      find.byWidgetPredicate((w) =>
          w is Image &&
          (w.image is FileImage
              ? (w.image as FileImage).file.path == photo.path
              : w.image is ResizeImage)),
      findsOneWidget,
    );
  });

  testWidgets('closing the camera adds nothing', (t) async {
    await openMenu(t, (_) async => null);
    await t.tap(find.text('Take a photo'));
    await t.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    expect(find.textContaining('Could not'), findsNothing);
  });

  testWidgets('says so when the camera is not allowed', (t) async {
    await openMenu(
      t,
      (_) async => throw PlatformException(code: 'camera_access_denied'),
    );
    await t.tap(find.text('Take a photo'));
    await t.pumpAndSettle();
    expect(find.textContaining('allow it in your phone settings'),
        findsOneWidget);
  });

  testWidgets('the menu fits a phone held sideways', (t) async {
    await openMenu(t, (_) async => null, size: const Size(700, 360));
    expect(t.takeException(), isNull);
    await t.scrollUntilVisible(find.text('Stickers'), 40,
        scrollable: find.ancestor(
            of: find.text('Take a photo'), matching: find.byType(Scrollable)));
  });
}
