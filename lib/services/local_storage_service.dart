import 'dart:convert';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:path_provider/path_provider.dart';

class LocalStorageService {
  Future<Directory> getDeerbooksDirectory() async {
    final dir = await getApplicationDocumentsDirectory();
    final deerbooksDir = Directory('${dir.path}/deerbooks');
    await deerbooksDir.create(recursive: true);
    return deerbooksDir;
  }

  Future<Directory> getBookclubDirectory(String bookclubId) async {
    final deerbooksDir = await getDeerbooksDirectory();
    final bookclubDir = Directory('${deerbooksDir.path}/bookclubs/$bookclubId');
    await bookclubDir.create(recursive: true);
    return bookclubDir;
  }

  Future<void> saveJsonFile(
    String bookclubId,
    String fileName,
    Map<String, dynamic> data,
  ) async {
    final directory = await getBookclubDirectory(bookclubId);
    final file = File('${directory.path}/$fileName');
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(data));
  }

  Future<Map<String, dynamic>?> loadJsonFile(
    String bookclubId,
    String fileName,
  ) async {
    final directory = await getBookclubDirectory(bookclubId);
    final file = File('${directory.path}/$fileName');

    if (!await file.exists()) {
      return null;
    }

    final contents = await file.readAsString();
    final decoded = jsonDecode(contents);

    if (decoded is Map<String, dynamic>) {
      return decoded;
    }

    return Map<String, dynamic>.from(decoded as Map);
  }

  Future<void> saveBookclub(
    String bookclubId,
    Map<String, dynamic> data,
  ) async {
    await saveJsonFile(bookclubId, 'bookclub.json', data);
  }

  Future<Map<String, dynamic>?> loadBookclub(String bookclubId) async {
    return loadJsonFile(bookclubId, 'bookclub.json');
  }

  Future<void> saveOwner(String bookclubId, Map<String, dynamic> data) async {
    await saveJsonFile(bookclubId, 'owner.json', data);
  }

  Future<Map<String, dynamic>?> loadOwner(String bookclubId) async {
    return loadJsonFile(bookclubId, 'owner.json');
  }

  Future<void> saveCurrentBook(
    String bookclubId,
    Map<String, dynamic> data,
  ) async {
    final directory = await getBookclubDirectory(bookclubId);
    final currentBookDirectory = Directory('${directory.path}/current_book');
    await currentBookDirectory.create(recursive: true);
    final file = File('${currentBookDirectory.path}/book.json');
    await file.writeAsString(jsonEncode(data));
  }

  Future<void> saveBookclubList(
    String userId,
    List<Map<String, dynamic>> data,
  ) async {
    final deerbooksDir = await getDeerbooksDirectory();
    final listDirectory = Directory('${deerbooksDir.path}/bookclubs/$userId');
    await listDirectory.create(recursive: true);
    final file = File('${listDirectory.path}/bookclub_list.json');
    await file.writeAsString(jsonEncode(data));
  }

  Future<List<Map<String, dynamic>>> loadBookclubList(
    String userId,
  ) async {
    final deerbooksDir = await getDeerbooksDirectory();
    final file = File('${deerbooksDir.path}/bookclubs/$userId/bookclub_list.json');

    if (!await file.exists()) {
      return [];
    }

    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is List) {
        return decoded
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
      }
    } catch (_) {
      return [];
    }

    return [];
  }

  Future<Map<String, dynamic>?> loadCurrentBook(String bookclubId) async {
    final directory = await getBookclubDirectory(bookclubId);
    final file = File('${directory.path}/current_book/book.json');

    if (!await file.exists()) {
      return null;
    }

    final decoded = jsonDecode(await file.readAsString());
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }

    return Map<String, dynamic>.from(decoded as Map);
  }

  Future<void> deleteCurrentBook(String bookclubId) async {
    final directory = await getBookclubDirectory(bookclubId);
    final currentBookDirectory = Directory('${directory.path}/current_book');
    if (await currentBookDirectory.exists()) {
      await currentBookDirectory.delete(recursive: true);
    }
  }

  Future<String?> getBookclubImagePath(String bookclubId) async {
    final directory = await getBookclubDirectory(bookclubId);
    final file = File('${directory.path}/bookclub_image.jpg');
    return (await file.exists()) ? file.path : null;
  }

  Future<File> saveBookclubImage(String bookclubId, File imageFile) async {
    final directory = await getBookclubDirectory(bookclubId);
    final targetFile = File('${directory.path}/bookclub_image.jpg');
    await targetFile.writeAsBytes(await imageFile.readAsBytes());
    return targetFile;
  }

  Future<String?> getOwnerAvatarPath(String bookclubId) async {
    final directory = await getBookclubDirectory(bookclubId);
    final file = File('${directory.path}/owner_avatar.jpg');
    return (await file.exists()) ? file.path : null;
  }

  Future<File> saveOwnerAvatar(String bookclubId, File avatarFile) async {
    final directory = await getBookclubDirectory(bookclubId);
    final targetFile = File('${directory.path}/owner_avatar.jpg');
    await targetFile.writeAsBytes(await avatarFile.readAsBytes());
    return targetFile;
  }

  Future<String?> getCurrentBookCoverPath(String bookclubId) async {
    final directory = await getBookclubDirectory(bookclubId);
    final file = File('${directory.path}/current_book/cover.jpg');
    return (await file.exists()) ? file.path : null;
  }

  Future<File> saveCurrentBookCover(String bookclubId, File coverFile) async {
    final directory = await getBookclubDirectory(bookclubId);
    final currentBookDirectory = Directory('${directory.path}/current_book');
    await currentBookDirectory.create(recursive: true);
    final targetFile = File('${currentBookDirectory.path}/cover.jpg');
    await targetFile.writeAsBytes(await coverFile.readAsBytes());
    return targetFile;
  }

  /// Saves a picture for offline use. The URL it came from is written next to
  /// it, so the same picture isn't downloaded again on every visit.
  Future<String?> saveRemoteImageToFile(
    String filePath,
    String remoteUrl,
  ) async {
    if (remoteUrl.isEmpty) {
      return null;
    }

    final client = HttpClient();
    try {
      final file = File(filePath);
      final source = File('$filePath.url');
      if (await file.exists() &&
          await source.exists() &&
          await source.readAsString() == remoteUrl) {
        return file.path;
      }

      final uri = Uri.parse(remoteUrl);
      final request = await client.getUrl(uri);
      final response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final bytes = await response.fold<List<int>>(
        <int>[],
        (previous, chunk) => previous..addAll(chunk),
      );

      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes);
      await source.writeAsString(remoteUrl);
      // same file path as the old picture, so drop the one in memory
      await FileImage(file).evict();
      return file.path;
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  Future<void> deleteBookclub(String bookclubId) async {
    final deerbooksDir = await getDeerbooksDirectory();
    final directory = Directory('${deerbooksDir.path}/bookclubs/$bookclubId');

    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  }
}