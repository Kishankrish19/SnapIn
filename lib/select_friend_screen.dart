import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:snapin/supabase_service.dart';
import 'package:snapin/chat_service.dart';
import 'package:snapin/google_auth_client.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'dart:io';

class SelectFriendScreen extends StatefulWidget {
  final GoogleSignInAccount user;
  final String imagePath;
  final String? caption;

  const SelectFriendScreen({
    super.key,
    required this.user,
    required this.imagePath,
    this.caption,
  });

  @override
  State<SelectFriendScreen> createState() => _SelectFriendScreenState();
}

class _SelectFriendScreenState extends State<SelectFriendScreen> {
  final SupabaseService _supabaseService = SupabaseService();
  final ChatService _chatService = ChatService();
  
  List<Map<String, dynamic>> _friendsOnSnapIn = [];
  bool _isLoading = true;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _fetchSnapInContacts();
  }

Future<void> _fetchSnapInContacts() async {
    // OLD WAY: FlutterContacts.getContacts... (SLOW)
    // NEW WAY: Just get friends from Supabase (FAST)
    final myFriends = await _supabaseService.getMyFriends(widget.user.email);

    if (mounted) {
      setState(() {
        _friendsOnSnapIn = myFriends;
        _isLoading = false;
      });
    }
  }

  // 2. The Big Send Function
  Future<void> _sendSnapTo(Map<String, dynamic> friend) async {
    setState(() => _isSending = true);

    try {
      // A. Upload to YOUR Google Drive (Hidden)
      final authHeaders = await widget.user.authHeaders;
      final authenticateClient = GoogleAuthClient(authHeaders);
      final driveApi = drive.DriveApi(authenticateClient);

      final File localFile = File(widget.imagePath);
      final drive.File fileMetadata = drive.File();
      
      String filename = widget.caption ?? "snap";
      if (filename.isEmpty) filename = "snap";
      
      fileMetadata.name = "${filename}_${DateTime.now().millisecondsSinceEpoch}.jpg";
      fileMetadata.parents = ['appDataFolder']; // Hidden folder

      final media = drive.Media(localFile.openRead(), localFile.lengthSync());
      final uploadedFile = await driveApi.files.create(fileMetadata, uploadMedia: media);

      // B. Send the "Link" (File ID) to the Friend via Supabase
      await _chatService.sendSnap(
        senderEmail: widget.user.email,
        receiverEmail: friend['email'], // Use the friend's email from Supabase
        fileId: uploadedFile.id!,
      );

      if (!mounted) return;
      
      // C. Success!
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Sent to ${friend['username']}!", style: const TextStyle(fontFamily: "Courier")),
        backgroundColor: Colors.white,
        behavior: SnackBarBehavior.floating,
      ));

      // Close everything and go back to camera
      Navigator.of(context).popUntil((route) => route.isFirst);

    } catch (e) {
      print("Send Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed: $e")));
      setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("SEND TO...", style: TextStyle(fontFamily: "Courier", color: Colors.white, letterSpacing: 2)),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _friendsOnSnapIn.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.signal_wifi_off, color: Colors.grey, size: 50),
                      const SizedBox(height: 20),
                      const Text("NO AGENTS FOUND", style: TextStyle(color: Colors.white, fontFamily: "Courier", fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      const Text("Invite friends from the Network tab.", style: TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _friendsOnSnapIn.length,
                  itemBuilder: (context, index) {
                    final friend = _friendsOnSnapIn[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      leading: CircleAvatar(
                        radius: 25,
                        backgroundColor: Colors.white24,
                        child: Text(friend['username'][0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                      title: Text(friend['username'], style: const TextStyle(color: Colors.white, fontFamily: "Courier", fontWeight: FontWeight.bold)),
                      subtitle: Text(friend['phone'], style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      trailing: _isSending
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : IconButton(
                              icon: const Icon(Icons.send, color: Colors.blueAccent),
                              onPressed: () => _sendSnapTo(friend),
                            ),
                      onTap: () => _isSending ? null : _sendSnapTo(friend),
                    );
                  },
                ),
    );
  }
}