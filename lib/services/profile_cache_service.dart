import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as image_package;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileCacheService {
  static const _cachePrefix = 'profile_metadata_';

  static String _cacheKey(String userId) => '$_cachePrefix$userId';

  static Future<Map<String, dynamic>?> load(String userId) async {
    final preferences = await SharedPreferences.getInstance();
    final encodedProfile = preferences.getString(_cacheKey(userId));

    if (encodedProfile == null || encodedProfile.isEmpty) {
      return null;
    }

    try {
      final decodedProfile = jsonDecode(encodedProfile);
      if (decodedProfile is Map<String, dynamic>) {
        return decodedProfile;
      }
    } catch (error) {
      print('PROFILE CACHE READ ERROR: $error');
    }

    return null;
  }

  static Future<void> save(
    String userId,
    Map<String, dynamic> profile,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_cacheKey(userId), jsonEncode(profile));
    print('PROFILE CACHE SAVED: ${_cacheKey(userId)}');
  }

  static Future<String?> cacheAvatarFromUrl(
    String userId,
    String? avatarUrl,
  ) async {
    if (avatarUrl == null || avatarUrl.isEmpty) return null;

    final cachedFile = await _avatarFile(userId, avatarUrl);
    if (await cachedFile.exists()) return cachedFile.path;

    try {
      final request = await HttpClient().getUrl(Uri.parse(avatarUrl));
      final response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (buffer, chunk) => buffer..addAll(chunk),
      );
      final decodedImage = image_package.decodeImage(bytes);
      if (decodedImage == null) return null;

      await cachedFile.writeAsBytes(
        image_package.encodeJpg(decodedImage, quality: 70),
        flush: true,
      );
      return cachedFile.path;
    } catch (error) {
      print('AVATAR CACHE DOWNLOAD ERROR: $error');
      return null;
    }
  }

  static Future<String?> cacheAvatarFromFile(
    String userId,
    String avatarUrl,
    File sourceFile,
  ) async {
    final cachedFile = await _avatarFile(userId, avatarUrl);
    final bytes = await sourceFile.readAsBytes();
    final decodedImage = image_package.decodeImage(bytes);
    if (decodedImage == null) return null;

    await cachedFile.writeAsBytes(
      image_package.encodeJpg(decodedImage, quality: 70),
      flush: true,
    );
    return cachedFile.path;
  }

  static Future<File> _avatarFile(String userId, String avatarUrl) async {
    final directory = await getApplicationSupportDirectory();
    final avatarDirectory = Directory('${directory.path}/profile_avatars');
    await avatarDirectory.create(recursive: true);
    final uri = Uri.parse(avatarUrl);
    final queryParameters = Map<String, String>.from(uri.queryParameters)
      ..remove('v');
    final cacheUrl = uri.replace(
      queryParameters: queryParameters.isEmpty ? null : queryParameters,
    );
    final fileKey = base64Url.encode(utf8.encode('$userId:$cacheUrl'));
    return File('${avatarDirectory.path}/$fileKey.jpg');
  }
}