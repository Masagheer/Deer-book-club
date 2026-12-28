import 'package:deer_bookclub_app/services/phone_paths.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const docs = '/var/mobile/Containers/Data/Application/NEW/Documents';

  test('a book saved before an iPhone update is found again', () {
    expect(
      movedPath(
        '/var/mobile/Containers/Data/Application/OLD/Documents/deerbooks/users/u1/My Book.epub',
        base: docs,
        folder: 'deerbooks',
      ),
      '$docs/deerbooks/users/u1/My Book.epub',
    );
  });

  test('paths that did not move, and empty ones, stay as they are', () {
    const now = '$docs/deerbooks/users/u1/cover_1.jpg';
    expect(movedPath(now, base: docs, folder: 'deerbooks'), now);
    expect(movedPath('', base: docs, folder: 'deerbooks'), '');
  });
}
