import 'package:deer_bookclub_app/screens/epub/reader/comments/comment_models.dart';
import 'package:deer_bookclub_app/screens/epub/reader/highlights/highlightable_text.dart';
import 'package:deer_bookclub_app/screens/epub/reader/models/reader_models.dart';
import 'package:deer_bookclub_app/screens/epub/reader/models/reader_settings.dart';
import 'package:deer_bookclub_app/screens/epub/reader/widgets/reader_page_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

const _one =
    'The deer stood at the edge of the clearing and listened. Nothing moved '
    'in the long grass, and the light was only beginning to reach the trees. '
    'She waited a little longer, as she always did, before stepping out.';
const _two =
    'By the time the sun was up she had crossed the stream twice, and the '
    'path behind her was already closing over with fern and shadow.';

final _bars = find.byKey(const ValueKey('comment-bar'));

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const ReaderSettings().bodyStyle;
    await GoogleFonts.pendingFonts();
  });

  CommentThread on(String id, String words, {int count = 1}) {
    final start = '$_one$_two'.indexOf(words);
    return CommentThread(
      id: id,
      start: start,
      end: start + words.length,
      quote: words,
      createdBy: 'x',
      count: count,
    );
  }

  Future<void> show(
    WidgetTester t,
    List<CommentThread> threads, {
    ReaderTheme theme = ReaderTheme.light,
    void Function(CommentThread)? onTapThread,
  }) async {
    t.view
      ..physicalSize = const Size(390, 520)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final settings = ReaderSettings(theme: theme);
    await t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          child: Material(
            color: settings.palette.background,
            child: ReaderPageContent(
              page: ReaderPage(0, [
                const ReaderPageItem(_one, false, 0),
                const ReaderPageItem(_two, false, _one.length),
              ]),
              settings: settings,
              highlights: const [],
              threads: threads,
              searchHit: null,
              onHighlight: (_, _, _, _) {},
              onAddNote: (_, _, _) {},
              onComment: (_, _, _) {},
              onTapHighlight: (_) {},
              onTapThread: onTapThread ?? (_) {},
              onTap: () {},
              onSelectionActive: (_) {},
              footer: const SizedBox(height: 44),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('commented text has a line beside it and no underline', (
    t,
  ) async {
    CommentThread? opened;
    await show(
      t,
      [on('a', 'Nothing moved in the long grass, and the light was only')],
      onTapThread: (x) => opened = x,
    );

    for (final text in t.widgetList<SelectableText>(
      find.byType(SelectableText),
    )) {
      text.textSpan!.visitChildren((s) {
        expect(s.style?.decoration, anyOf(isNull, TextDecoration.none));
        return true;
      });
    }

    expect(_bars, findsOneWidget);
    final bar = t.getRect(_bars);
    final text = t.getRect(find.byType(SelectableText).first);
    expect(bar.right, lessThan(text.left));
    expect(bar.left, greaterThan(0));
    expect(bar.top, greaterThan(text.top));
    expect(bar.bottom, lessThan(text.bottom));

    await t.tap(find.byIcon(Icons.chat_bubble));
    expect(opened?.id, 'a');
  });

  testWidgets('comments on the same line share one line in the margin', (
    t,
  ) async {
    await show(t, [on('a', 'The deer'), on('b', 'stood at')]);
    expect(_bars, findsOneWidget);
    await show(t, [on('a', 'The deer'), on('b', 'stepping out')]);
    expect(_bars, findsNWidgets(2));
    await show(t, const []);
    expect(_bars, findsNothing);
    expect(find.byType(HighlightableText), findsNWidgets(2));
  });
}
