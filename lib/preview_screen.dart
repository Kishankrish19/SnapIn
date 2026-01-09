import 'package:flutter/material.dart';
import 'dart:io';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:snapin/google_auth_client.dart';
import 'package:snapin/select_friend_screen.dart';

class PreviewScreen extends StatefulWidget {
  final String imagePath;
  final GoogleSignInAccount user;

  const PreviewScreen({super.key, required this.imagePath, required this.user});

  @override
  State<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends State<PreviewScreen> {
  final TextEditingController _captionController = TextEditingController();

  void _uploadInBackground() async {
    try {
      final authHeaders = await widget.user.authHeaders;
      final authenticateClient = GoogleAuthClient(authHeaders);
      final driveApi = drive.DriveApi(authenticateClient);

      final File localFile = File(widget.imagePath);
      final drive.File fileMetadata = drive.File();
      
      String caption = _captionController.text.trim();
      if (caption.isEmpty) caption = "snap";
      
      fileMetadata.name = "${caption}_${DateTime.now().millisecondsSinceEpoch}.jpg";
      fileMetadata.parents = ['appDataFolder'];

      final media = drive.Media(localFile.openRead(), localFile.lengthSync());
      await driveApi.files.create(fileMetadata, uploadMedia: media);
      print("Background Upload Success");
    } catch (e) {
      print("Background Upload Failed: $e");
    }
  }

void _handleSend() {
    // Navigate to "Select Friend" screen
    // We pass the image path and caption
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SelectFriendScreen(
          user: widget.user,
          imagePath: widget.imagePath,
          caption: _captionController.text.trim(),
        ),
      ),
    );
  }

  void _deleteAndRetake() {
    // Just go back; the temp file will be overwritten next time
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      // Resize to avoid keyboard covering text field
      resizeToAvoidBottomInset: true, 
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. The Image (With Zoom Support)
          InteractiveViewer(
            panEnabled: true, // Allow panning
            minScale: 1.0,
            maxScale: 4.0,    // Allow 4x zoom
            child: Image.file(File(widget.imagePath), fit: BoxFit.contain),
          ),

          // 2. Dark Gradient
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              height: 150,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.black.withOpacity(0.8), Colors.transparent],
                ),
              ),
            ),
          ),

          // 3. Top Controls (Close / Delete)
          Positioned(
            top: 50, left: 20, right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Close / Retake
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: _deleteAndRetake,
                ),
                // Trash / Delete icon specifically
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 30),
                  onPressed: _deleteAndRetake,
                ),
              ],
            ),
          ),

          // 4. Caption Bar
          Positioned(
            bottom: 100, left: 20, right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white30),
              ),
              child: TextField(
                controller: _captionController,
                style: const TextStyle(color: Colors.white, fontFamily: 'Courier'),
                decoration: const InputDecoration(
                  hintText: "Add a caption...",
                  hintStyle: TextStyle(color: Colors.white54, fontFamily: 'Courier'),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),

          // 5. Send Button
          Positioned(
            bottom: 30, right: 30,
            child: GestureDetector(
              onTap: _handleSend,
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: Colors.white.withOpacity(0.3), blurRadius: 10, spreadRadius: 2)
                  ],
                ),
                child: const Icon(Icons.arrow_forward, color: Colors.black, size: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }
}