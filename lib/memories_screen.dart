import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:snapin/google_auth_client.dart';
import 'package:snapin/cache_manager.dart';
import 'dart:io';
import 'package:snapin/image_viewer_screen.dart';

class MemoriesScreen extends StatefulWidget {
  final GoogleSignInAccount user;

  const MemoriesScreen({super.key, required this.user});

  @override
  State<MemoriesScreen> createState() => _MemoriesScreenState();
}

class _MemoriesScreenState extends State<MemoriesScreen> {
  List<drive.File> _files = [];
  bool _isLoading = true;
  final CacheManager _cacheManager = CacheManager();

  @override
  void initState() {
    super.initState();
    _fetchMemories();
  }

  Future<void> _fetchMemories() async {
    try {
      final authHeaders = await widget.user.authHeaders;
      final authenticateClient = GoogleAuthClient(authHeaders);
      final driveApi = drive.DriveApi(authenticateClient);

      // Query: List hidden files
      final fileList = await driveApi.files.list(
        q: "'appDataFolder' in parents",
        spaces: 'appDataFolder',
        $fields: "files(id, name, thumbnailLink, createdTime)", // Request thumbnailLink!
        orderBy: "createdTime desc"
      );

      setState(() {
        _files = fileList.files ?? [];
        _isLoading = false;
      });
    } catch (e) {
      print("Error fetching memories: $e");
      setState(() => _isLoading = false);
    }
  }

  // Logic: Load from Cache OR Download from Drive
  Future<File?> _loadImage(drive.File file, drive.DriveApi driveApi) async {
    // 1. Check Cache
    File? cachedFile = await _cacheManager.getCachedFile(file.id!);
    if (cachedFile != null) {
      return cachedFile;
    }

    // 2. If not in cache, download it
    // Note: thumbnailLink from Drive is often restricted, so we download the file content directly
    try {
      drive.Media fileMedia = await driveApi.files.get(
        file.id!,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      List<int> bytes = [];
      await fileMedia.stream.listen((data) {
        bytes.addAll(data);
      }).asFuture();

      // 3. Save to Cache
      return await _cacheManager.saveToCache(file.id!, bytes);
    } catch (e) {
      print("Download Error: $e");
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("VAULT", style: TextStyle(fontFamily: "Courier", color: Colors.white, letterSpacing: 2)),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          // Clear Cache Button
          IconButton(
            icon: const Icon(Icons.delete_sweep),
            onPressed: () {
              _cacheManager.clearCache();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Cache Cleared")));
              setState(() {}); // Refresh UI
            },
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : GridView.builder(
              padding: const EdgeInsets.all(10),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, // 3 Columns
                crossAxisSpacing: 5,
                mainAxisSpacing: 5,
              ),
              itemCount: _files.length,
              itemBuilder: (context, index) {
                final file = _files[index];
                return FutureBuilder<File?>(
                  future: _getImageFile(file),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.done && snapshot.data != null) {
                      return GestureDetector(
                        onTap: () async {
                          // Open the viewer
                          bool? deleted = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ImageViewerScreen(
                                imageFile: snapshot.data!,
                                fileId: file.id!,
                                user: widget.user,
                              ),
                            ),
                          );

                          // If deleted, refresh the list
                          if (deleted == true) {
                            setState(() {
                              _files.removeAt(index);
                            });
                          }
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(5),
                          child: Image.file(snapshot.data!, fit: BoxFit.cover),
                        ),
                      );
                    } else {
                      return Container(
                        color: Colors.grey[900],
                        child: const Center(child: Icon(Icons.lock, color: Colors.white24, size: 20)),
                      );
                    }
                  },
                );
              },
            ),
    );
  }

  // Helper to get image file with Auth
  Future<File?> _getImageFile(drive.File file) async {
    final authHeaders = await widget.user.authHeaders;
    final authenticateClient = GoogleAuthClient(authHeaders);
    final driveApi = drive.DriveApi(authenticateClient);
    return _loadImage(file, driveApi);
  }
}