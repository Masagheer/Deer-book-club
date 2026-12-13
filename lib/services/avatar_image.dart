// import 'package:flutter/widgets.dart';

// ImageProvider avatarProvider(String? path) {
//   if (path == null || path.isEmpty) {
//     return const AssetImage('assets/pfp.png');
//   }
//   if (path.startsWith('http')) {
//     return NetworkImage(path);
//   }
//   return AssetImage(path);
// }

export 'package:deer_bookclub_app/widgets/avatars/user_avatar.dart'
    show avatarProvider;