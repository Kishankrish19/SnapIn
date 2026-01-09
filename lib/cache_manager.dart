import 'dart:io';
import 'package:path_provider/path_provider.dart';

class CacheManager {
  // Get the directory where we store hidden cache
  Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  // Check if file exists in cache
  Future<File?> getCachedFile(String fileId) async {
    final path = await _localPath;
    final file = File('$path/$fileId.jpg');
    if (await file.exists()) {
      return file;
    }
    return null;
  }

  // Save a file to cache
  Future<File> saveToCache(String fileId, List<int> bytes) async {
    final path = await _localPath;
    final file = File('$path/$fileId.jpg');
    return file.writeAsBytes(bytes);
  }

  // Clear all cache (User requested feature)
  Future<void> clearCache() async {
    final path = await _localPath;
    final dir = Directory(path);
    dir.listSync().forEach((FileSystemEntity entity) {
      if (entity is File && entity.path.endsWith('.jpg')) {
        entity.deleteSync();
      }
    });
    print("Cache Cleared!");
  }
}