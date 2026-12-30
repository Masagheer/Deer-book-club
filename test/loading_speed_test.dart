import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:deer_bookclub_app/screens/bookclub/bookclubs_page.dart';
import 'package:deer_bookclub_app/screens/epub/reader/comments/comment_service.dart';
import 'package:deer_bookclub_app/screens/epub/reader/copies/epub_check.dart';
import 'package:deer_bookclub_app/screens/epub/reader/services/epub_parser.dart';
import 'package:deer_bookclub_app/services/epub_metadata.dart';
import 'package:deer_bookclub_app/services/image_cache.dart';
import 'package:deer_bookclub_app/services/local_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'support/fake_backend.dart';

Uint8List _epub({required int coverWidth}) {
  final archive = Archive();
  void add(String name, List<int> data) =>
      archive.addFile(ArchiveFile(name, data.length, data));
  add('mimetype', utf8.encode('application/epub+zip'));
  add('META-INF/container.xml', utf8.encode('''<?xml version="1.0"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
<rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>'''));
  add('OEBPS/content.opf', utf8.encode('''<?xml version="1.0"?>
<package xmlns="http://www.idpf.org/2007/opf" unique-identifier="id" version="2.0">
<metadata xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:opf="http://www.idpf.org/2007/opf">
<dc:title>The Quiet Deer</dc:title><dc:creator>A. Writer</dc:creator><dc:language>en</dc:language>
<dc:identifier id="id">x</dc:identifier><meta name="cover" content="cover"/></metadata>
<manifest><item id="ncx" href="toc.ncx" media-type="application/x-dtbncx+xml"/>
<item id="c1" href="c1.xhtml" media-type="application/xhtml+xml"/>
<item id="cover" href="cover.jpg" media-type="image/jpeg"/></manifest>
<spine toc="ncx"><itemref idref="c1"/></spine></package>'''));
  add('OEBPS/toc.ncx', utf8.encode('''<?xml version="1.0"?>
<ncx xmlns="http://www.daisy.org/z3986/2005/ncx/" version="2005-1"><head><meta name="dtb:uid" content="x"/></head>
<docTitle><text>The Quiet Deer</text></docTitle><navMap><navPoint id="n1" playOrder="1">
<navLabel><text>One</text></navLabel><content src="c1.xhtml"/></navPoint></navMap></ncx>'''));
  add('OEBPS/c1.xhtml', utf8.encode(
      '<html><body><h1>One</h1><p>It was quiet.</p><p>Then a deer.</p></body></html>'));
  final cover = img.Image(coverWidth, coverWidth * 3 ~/ 2);
  img.fill(cover, img.getColor(200, 60, 90));
  add('OEBPS/cover.jpg', img.encodeJpg(cover));
  return Uint8List.fromList(ZipEncoder().encode(archive)!);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('deer');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => temp.path);
  });
  tearDown(() => temp.deleteSync(recursive: true));

  test('pictures are kept on the phone and decoded small', () {
    final thumb = netImage('https://x.test/a.jpg') as ResizeImage;
    expect(thumb.width, kThumbWidth);
    expect(thumb.imageProvider, isA<CachedNetworkImageProvider>());
    expect(netImage('https://x.test/a.jpg', width: null),
        isA<CachedNetworkImageProvider>());
  });

  test('a big epub cover is made smaller, the details stay right', () async {
    final file = File('${temp.path}/b.epub')
      ..writeAsBytesSync(_epub(coverWidth: 1600));
    final book = await readEpubMetadata(file.path);
    expect(book.title, 'The Quiet Deer');
    expect(book.author, 'A. Writer');
    expect(book.chapterCount, 1);
    final cover = img.decodeJpg(book.coverJpg!)!;
    expect((cover.width, cover.height), (800, 1200));
  });

  test('parsing in the background gives the same book', () async {
    final bytes = _epub(coverWidth: 100);
    final here = await EpubParser().parse(bytes);
    final (there, _) = await EpubCheck.open(bytes, null);
    List<String> text(book) => [
          for (final c in book.chapters)
            for (final b in c.blocks) '${c.title}|${b.text}|${b.heading}'
        ];
    expect(text(there), text(here));
    expect(text(there), hasLength(3));
    expect(there.toc.single.charOffset, here.toc.single.charOffset);
  });

  test('a club picture is downloaded once, and again when it changes',
      () async {
    HttpOverrides.global = null;
    var downloads = 0;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) {
      downloads++;
      r.response
        ..add(utf8.encode(r.uri.query))
        ..close();
    });
    final url = 'http://127.0.0.1:${server.port}/cover.jpg';
    final target = '${temp.path}/club/cover.jpg';
    final storage = LocalStorageService();

    expect(await storage.saveRemoteImageToFile(target, '$url?v=1'), target);
    expect(await storage.saveRemoteImageToFile(target, '$url?v=1'), target);
    expect(downloads, 1);
    await storage.saveRemoteImageToFile(target, '$url?v=2');
    expect(downloads, 2);
    expect(File(target).readAsStringSync(), 'v=2');
    await server.close(force: true);
  });

  test('names for a comment thread come in one request', () async {
    final backend = await FakeBackend.start();
    Map<String, dynamic> comment(String id, String user) => {
          'id': id, 'parent_id': null, 'user_id': user, 'body': 'hi',
          'media_url': null, 'media_type': null,
          'created_at': '2026-12-01T00:00:00Z', 'comment_likes': [],
        };
    backend.answers['comments'] = [
      comment('1', 'u1'), comment('2', 'u2'), comment('3', 'u1'),
    ];
    backend.answers['get_profiles_basic'] = [
      {'id': 'u1', 'username': 'Ann', 'avatar_url': 'pfp2'},
      {'id': 'u2', 'username': 'Bo', 'avatar_url': null},
    ];
    final list = await CommentService.loadComments('t');
    expect(list.map((c) => c.name), ['Ann', 'Bo', 'Ann']);
    expect(backend.bodies('POST', 'get_profiles_basic'), hasLength(1));
  });

  testWidgets('my clubs load in one request, newest first, with my role',
      (tester) async {
    tester.view.physicalSize = const Size(2400, 3200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      final backend = await FakeBackend.start();
      Map<String, dynamic> club(String name, String day) => {
            'id': name, 'name': name, 'bio': '', 'image_url': null,
            'owner_id': myId, 'created_at': day,
          };
      backend.answers['bookclub_members'] = [
        {'role': 'member', 'bookclubs': club('Older', '2026-01-01T00:00:00Z')},
        {'role': 'owner', 'bookclubs': club('Newer', '2026-05-01T00:00:00Z')},
      ];
      backend.answers['profiles'] = [
        {'id': myId, 'username': 'reader', 'avatar_url': 'pfp1'},
      ];
      await tester.pumpWidget(const MaterialApp(home: BookclubPage()));
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await tester.pump();

      expect(backend.calls.where((c) => c.name == 'bookclub_members').length, 1);
      expect(backend.calls.where((c) => c.name == 'bookclubs'), isEmpty);
      final saved = await LocalStorageService().loadBookclubList(myId);
      expect(saved.map((c) => '${c['name']} ${c['role']}'),
          ['Newer owner', 'Older member']);
    });
    expect(find.text('Newer'), findsOneWidget);
    expect(find.text('Older'), findsOneWidget);
  });
}
