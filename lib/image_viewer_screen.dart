import 'package:flutter/material.dart';
import 'dart:io';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:snapin/google_auth_client.dart';

class ImageViewerScreen extends StatelessWidget {
  final File imageFile;
  final String fileId;
  final GoogleSignInAccount user;

  const ImageViewerScreen({
    super.key, 
    required this.imageFile, 
    required this.fileId, 
    required this.user
  });

  Future<void> _deleteFile(BuildContext context) async {
    try {
      final authHeaders = await user.authHeaders;
      final authenticateClient = GoogleAuthClient(authHeaders);
      final driveApi = drive.DriveApi(authenticateClient);

      await driveApi.files.delete(fileId);
      
      if (context.mounted) {
        Navigator.pop(context, true); // Return 'true' to indicate deletion
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Snap Deleted forever.")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Delete failed: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: () => _deleteFile(context),
          ),
        ],
      ),
      body: Center(
        // ALLOWS PINCH TO ZOOM
        child: InteractiveViewer(
          panEnabled: true,
          minScale: 0.5,
          maxScale: 4.0,
          child: Image.file(imageFile),
        ),
      ),
    );
  }
}