import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:snapin/chat_service.dart';
import 'package:timeago/timeago.dart' as timeago;

class InboxScreen extends StatefulWidget {
  final GoogleSignInAccount user;

  const InboxScreen({super.key, required this.user});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  final ChatService _chatService = ChatService();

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
        title: const Text("INBOX", style: TextStyle(color: Colors.white, fontFamily: "Courier", letterSpacing: 2)),
        centerTitle: true,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: _chatService.getInboxStream(widget.user.email),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.white));
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                "NO TRANSMISSIONS",
                style: TextStyle(color: Colors.grey, fontFamily: "Courier"),
              ),
            );
          }

          final messages = snapshot.data!;

          return ListView.builder(
            itemCount: messages.length,
            itemBuilder: (context, index) {
              final msg = messages[index];
              final bool amISender = msg['sender_email'] == widget.user.email;
              final String otherEmail = amISender ? msg['receiver_email'] : msg['sender_email'];
              final bool isOpened = msg['status'] == 'opened';
              final DateTime time = DateTime.parse(msg['created_at']);

              return ListTile(
                leading: _buildStatusIcon(amISender, isOpened),
                title: Text(
                  otherEmail.split('@')[0], // Show username (part before @)
                  style: const TextStyle(color: Colors.white, fontFamily: "Courier", fontWeight: FontWeight.bold),
                ),
                subtitle: Row(
                  children: [
                    Text(
                      amISender ? "Sent" : "New Snap",
                      style: TextStyle(
                        color: (amISender || isOpened) ? Colors.grey : Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "• ${timeago.format(time, locale: 'en_short')}",
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ],
                ),
                onTap: () {
                  // TODO: Open the Snap!
                  if (!amISender && !isOpened) {
                    _chatService.markAsOpened(msg['id']); // Mark read on tap
                  }
                },
              );
            },
          );
        },
      ),
    );
  }

  // Visual Indicator (Square = Sent, Arrow = Delivered, Hollow = Opened)
  Widget _buildStatusIcon(bool amISender, bool isOpened) {
    if (amISender) {
      // I sent it
      return Icon(
        isOpened ? Icons.panorama_fish_eye : Icons.change_history, // Hollow arrow if opened
        color: isOpened ? Colors.grey : Colors.redAccent,
        size: 18,
      );
    } else {
      // I received it
      return Container(
        width: 15,
        height: 15,
        decoration: BoxDecoration(
          color: isOpened ? Colors.transparent : Colors.redAccent,
          border: Border.all(color: isOpened ? Colors.grey : Colors.redAccent, width: 2),
          borderRadius: BorderRadius.circular(4), // Square for received
        ),
      );
    }
  }
}