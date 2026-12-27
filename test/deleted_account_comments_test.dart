import 'package:deer_bookclub_app/screens/epub/reader/comments/comment_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_backend.dart';

void main() {
  test('a thread still opens after someone in it deleted their account',
      () async {
    final backend = await FakeBackend.start();
    Map<String, dynamic> comment(String id, String? user, String? parent) => {
          'id': id,
          'parent_id': parent,
          'user_id': user,
          'body': user == null ? 'This comment was deleted' : 'I agree',
          'media_url': null,
          'media_type': null,
          'created_at': '2026-12-27T12:00:00Z',
          'comment_likes': [],
        };
    backend.answers['comments'] = [
      comment('c1', null, null),
      comment('c2', myId, 'c1'),
    ];
    backend.answers['get_profiles_basic'] = [
      {'id': myId, 'username': 'reader', 'avatar_url': 'pfp3'}
    ];

    final comments = await CommentService.loadComments('t1');

    expect(comments.map((c) => c.name), ['Deleted account', 'reader']);
    expect(comments.first.userId, isNot(myId));
    expect(comments.last.parentId, 'c1');
  });
}
