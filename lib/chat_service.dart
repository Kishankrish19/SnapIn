import 'package:supabase_flutter/supabase_flutter.dart';

class ChatService {
  final SupabaseClient _client = Supabase.instance.client;

  // 1. Send a Snap (Signal)
  // We don't send the file (that's in Drive), we send the "Key" (File ID).
  Future<void> sendSnap({
    required String senderEmail,
    required String receiverEmail,
    required String fileId,
  }) async {
    await _client.from('messages').insert({
      'sender_email': senderEmail,
      'receiver_email': receiverEmail,
      'file_id': fileId,
      'status': 'sent',
    });
  }

  // 2. Stream Inbox (Realtime Listener)
  // This listens for NEW messages instantly.
  Stream<List<Map<String, dynamic>>> getInboxStream(String myEmail) {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((data) {
          // Filter locally for now (Simple & Fast)
          return data.where((msg) => 
            msg['receiver_email'] == myEmail || msg['sender_email'] == myEmail
          ).toList();
        });
  }

  // 3. Mark as Opened
  Future<void> markAsOpened(String messageId) async {
    await _client.from('messages').update({'status': 'opened'}).eq('id', messageId);
  }
}